import json
import base64
import logging
from typing import Optional
from google.oauth2.credentials import Credentials
from google.auth.transport.requests import Request
from googleapiclient.discovery import build
from google_auth_oauthlib.flow import Flow
from ..core.security import encrypt_token, decrypt_token
from ..config import get_settings

settings = get_settings()
logger = logging.getLogger(__name__)

SCOPES = ["https://www.googleapis.com/auth/gmail.readonly"]

BANK_SENDERS = [
    "alerts@hdfcbank.net",
    "alerts@icicibank.com",
    "alerts@axisbank.com",
    "sbi.alert@sbi.co.in",
    "alerts@kotak.com",
    "alerts@yesbank.in",
    "notify@paytm.com",
    "noreply@google.com",
    "alerts@indusind.com",
    "alerts@sc.com",
    "noreply@phonepe.com",
]


def _build_flow(redirect_uri: str) -> Flow:
    client_config = {
        "web": {
            "client_id": settings.gmail_client_id,
            "client_secret": settings.gmail_client_secret,
            "auth_uri": "https://accounts.google.com/o/oauth2/auth",
            "token_uri": "https://oauth2.googleapis.com/token",
            "redirect_uris": [redirect_uri],
        }
    }
    flow = Flow.from_client_config(client_config, scopes=SCOPES)
    flow.redirect_uri = redirect_uri
    return flow


def get_auth_url(redirect_uri: str) -> tuple[str, str]:
    """Returns (auth_url, state)."""
    flow = _build_flow(redirect_uri)
    auth_url, state = flow.authorization_url(
        access_type="offline",
        include_granted_scopes="true",
        prompt="consent",
    )
    return auth_url, state


def exchange_code(code: str, redirect_uri: str) -> bytes:
    """Exchange auth code for tokens, return AES-256-GCM encrypted bytes."""
    flow = _build_flow(redirect_uri)
    flow.fetch_token(code=code)
    creds = flow.credentials
    token_data = {
        "token": creds.token,
        "refresh_token": creds.refresh_token,
        "token_uri": creds.token_uri,
        "client_id": creds.client_id,
        "client_secret": creds.client_secret,
        "scopes": list(creds.scopes) if creds.scopes else SCOPES,
    }
    return encrypt_token(json.dumps(token_data))


def load_credentials(encrypted_token: bytes) -> Optional[Credentials]:
    """Decrypt stored token and return a valid Credentials object (refreshes if expired)."""
    try:
        data = json.loads(decrypt_token(encrypted_token))
        creds = Credentials(
            token=data["token"],
            refresh_token=data.get("refresh_token"),
            token_uri=data.get("token_uri", "https://oauth2.googleapis.com/token"),
            client_id=data.get("client_id", settings.gmail_client_id),
            client_secret=data.get("client_secret", settings.gmail_client_secret),
            scopes=data.get("scopes", SCOPES),
        )
        if creds.expired and creds.refresh_token:
            creds.refresh(Request())
        return creds
    except Exception:
        logger.exception("Failed to load Gmail credentials")
        return None


def fetch_bank_emails(credentials: Credentials, max_results: int = 100) -> list[dict]:
    """Fetch bank transaction emails from the last 30 days."""
    service = build("gmail", "v1", credentials=credentials, cache_discovery=False)
    sender_query = " OR ".join(f"from:{s}" for s in BANK_SENDERS)
    query = f"({sender_query}) newer_than:30d"

    result = service.users().messages().list(
        userId="me", q=query, maxResults=max_results
    ).execute()

    emails = []
    for msg_ref in result.get("messages", []):
        try:
            msg = service.users().messages().get(
                userId="me", id=msg_ref["id"], format="full"
            ).execute()
            emails.append(_extract_email_data(msg))
        except Exception:
            logger.warning("Failed to fetch email %s", msg_ref["id"])

    return emails


def _extract_email_data(msg: dict) -> dict:
    headers = {h["name"].lower(): h["value"] for h in msg["payload"].get("headers", [])}
    return {
        "id": msg["id"],
        "subject": headers.get("subject", ""),
        "from": headers.get("from", ""),
        "date": headers.get("date", ""),
        "body": _get_body(msg["payload"]),
        "internal_date": int(msg.get("internalDate", 0)),
    }


def _get_body(payload: dict) -> str:
    if payload.get("mimeType") == "text/plain":
        data = payload.get("body", {}).get("data", "")
        if data:
            return base64.urlsafe_b64decode(data + "==").decode("utf-8", errors="ignore")
    for part in payload.get("parts", []):
        text = _get_body(part)
        if text:
            return text
    return ""
