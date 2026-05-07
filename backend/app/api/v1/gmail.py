from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from datetime import datetime, timezone
from uuid import UUID
from typing import Optional
from ...core.database import get_db
from ...models.user import User
from ...models.account import Account
from ...models.transaction import Transaction
from ...models.category import Category
from ..deps import get_current_user
from ...services import gmail_service, email_parser_service, ml_service
from ...schemas.gmail import (
    GmailAuthUrlResponse,
    GmailTokenExchangeRequest,
    GmailStatusResponse,
    GmailSyncResponse,
    ParsedTransactionItem,
    SmsParseBatchRequest,
    SmsParseBatchResponse,
    CategorizeRequest,
    CategorizeResponse,
    BatchCategorizeRequest,
    BatchCategorizeResponse,
)

router = APIRouter(tags=["gmail"])


# ── Gmail OAuth ─────────────────────────────────────────────────────────────

@router.get("/gmail/auth-url", response_model=GmailAuthUrlResponse)
async def get_gmail_auth_url(
    redirect_uri: str = Query(..., description="Custom scheme URI for mobile OAuth callback"),
    current_user: User = Depends(get_current_user),
):
    auth_url, state = gmail_service.get_auth_url(redirect_uri)
    return GmailAuthUrlResponse(auth_url=auth_url, state=state)


@router.post("/gmail/exchange-token", response_model=GmailStatusResponse)
async def exchange_gmail_token(
    body: GmailTokenExchangeRequest,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    try:
        encrypted = gmail_service.exchange_code(body.code, body.redirect_uri)
    except Exception as exc:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=f"Token exchange failed: {exc}")
    current_user.gmail_token_enc = encrypted
    await db.flush()
    return GmailStatusResponse(connected=True, email=current_user.email)


@router.get("/gmail/status", response_model=GmailStatusResponse)
async def gmail_status(current_user: User = Depends(get_current_user)):
    return GmailStatusResponse(
        connected=current_user.gmail_token_enc is not None,
        email=current_user.email if current_user.gmail_token_enc else None,
    )


@router.delete("/gmail/disconnect", status_code=status.HTTP_204_NO_CONTENT)
async def disconnect_gmail(
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    current_user.gmail_token_enc = None
    current_user.gmail_history_id = None
    await db.flush()


# ── Gmail Sync ───────────────────────────────────────────────────────────────

@router.post("/gmail/sync", response_model=GmailSyncResponse)
async def sync_gmail(
    account_id: Optional[UUID] = Query(None, description="Account to assign imported transactions to"),
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    if not current_user.gmail_token_enc:
        raise HTTPException(status_code=400, detail="Gmail not connected")

    creds = gmail_service.load_credentials(current_user.gmail_token_enc)
    if not creds:
        current_user.gmail_token_enc = None
        await db.flush()
        raise HTTPException(status_code=401, detail="Gmail credentials expired — please reconnect")

    # Resolve target account
    resolved_account_id = await _resolve_account(db, current_user.id, account_id)
    if not resolved_account_id:
        raise HTTPException(status_code=400, detail="No account found — create an account first")

    emails = gmail_service.fetch_bank_emails(creds)
    predictor = ml_service.get_predictor()

    # Collect existing source_refs to skip duplicates
    existing = await db.execute(
        select(Transaction.source_ref).where(
            Transaction.user_id == current_user.id,
            Transaction.source == "gmail",
        )
    )
    seen_refs = {row[0] for row in existing.all() if row[0]}

    imported, skipped = 0, 0
    items: list[ParsedTransactionItem] = []

    for email in emails:
        if email["id"] in seen_refs:
            skipped += 1
            continue

        parsed = email_parser_service.parse_email(email)
        if not parsed or not parsed.amount:
            skipped += 1
            continue

        cat_name, confidence = predictor.predict(parsed.merchant or "", parsed.description)
        category_id = await _resolve_category(db, current_user.id, cat_name)

        txn = Transaction(
            user_id=current_user.id,
            account_id=resolved_account_id,
            category_id=category_id,
            type=parsed.type,
            amount=parsed.amount,
            currency="INR",
            description=parsed.description,
            merchant=parsed.merchant,
            source="gmail",
            source_ref=email["id"],
            transaction_date=parsed.date or datetime.now(timezone.utc),
        )
        db.add(txn)
        await db.flush()

        items.append(ParsedTransactionItem(
            source_ref=email["id"],
            amount=parsed.amount,
            type=parsed.type,
            merchant=parsed.merchant,
            description=parsed.description,
            date=parsed.date or datetime.now(timezone.utc),
            bank=parsed.bank,
            suggested_category=cat_name,
            confidence=round(confidence, 4),
            account_id=resolved_account_id,
            transaction_id=txn.id,
        ))
        imported += 1

    return GmailSyncResponse(imported=imported, skipped=skipped, transactions=items)


# ── SMS Batch Import ─────────────────────────────────────────────────────────

@router.post("/sms/import", response_model=SmsParseBatchResponse)
async def import_sms_batch(
    body: SmsParseBatchRequest,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    predictor = ml_service.get_predictor()

    existing = await db.execute(
        select(Transaction.source_ref).where(
            Transaction.user_id == current_user.id,
            Transaction.source == "sms",
        )
    )
    seen_refs = {row[0] for row in existing.all() if row[0]}

    imported, skipped = 0, 0
    items: list[ParsedTransactionItem] = []

    for msg in body.messages:
        ref = str(msg.get("date_ms", "")) + msg.get("address", "")
        if ref in seen_refs:
            skipped += 1
            continue

        parsed = email_parser_service.parse_sms(msg.get("body", ""), msg.get("address", ""))
        if not parsed or not parsed.amount:
            skipped += 1
            continue

        cat_name, confidence = predictor.predict(parsed.merchant or "", parsed.description)
        category_id = await _resolve_category(db, current_user.id, cat_name)

        date_ms = msg.get("date_ms", 0)
        txn_date = datetime.fromtimestamp(date_ms / 1000, tz=timezone.utc) if date_ms else datetime.now(timezone.utc)

        txn = Transaction(
            user_id=current_user.id,
            account_id=body.account_id,
            category_id=category_id,
            type=parsed.type,
            amount=parsed.amount,
            currency="INR",
            description=parsed.description[:255],
            merchant=parsed.merchant,
            source="sms",
            source_ref=ref,
            transaction_date=txn_date,
        )
        db.add(txn)
        await db.flush()

        items.append(ParsedTransactionItem(
            source_ref=ref,
            amount=parsed.amount,
            type=parsed.type,
            merchant=parsed.merchant,
            description=parsed.description,
            date=txn_date,
            bank=parsed.bank,
            suggested_category=cat_name,
            confidence=round(confidence, 4),
            account_id=body.account_id,
            transaction_id=txn.id,
        ))
        imported += 1

    return SmsParseBatchResponse(imported=imported, skipped=skipped, transactions=items)


# ── ML Categorization ─────────────────────────────────────────────────────────

@router.post("/categorize", response_model=CategorizeResponse)
async def categorize(body: CategorizeRequest, current_user: User = Depends(get_current_user)):
    cat, conf = ml_service.get_predictor().predict(body.merchant, body.description)
    return CategorizeResponse(category=cat, confidence=round(conf, 4))


@router.post("/categorize/batch", response_model=BatchCategorizeResponse)
async def categorize_batch(
    body: BatchCategorizeRequest,
    current_user: User = Depends(get_current_user),
):
    predictor = ml_service.get_predictor()
    results = predictor.predict_batch(
        [{"merchant": i.merchant, "description": i.description} for i in body.items]
    )
    return BatchCategorizeResponse(results=results)


# ── Helpers ──────────────────────────────────────────────────────────────────

async def _resolve_account(db: AsyncSession, user_id: UUID, account_id: Optional[UUID]) -> Optional[UUID]:
    if account_id:
        result = await db.execute(
            select(Account.id).where(Account.id == account_id, Account.user_id == user_id)
        )
        return result.scalar_one_or_none()
    # Auto-pick first active account
    result = await db.execute(
        select(Account.id).where(Account.user_id == user_id, Account.is_active == True).limit(1)
    )
    return result.scalar_one_or_none()


async def _resolve_category(db: AsyncSession, user_id: UUID, name: str) -> Optional[UUID]:
    result = await db.execute(
        select(Category.id).where(
            Category.name == name,
            (Category.user_id == user_id) | (Category.user_id.is_(None)),
        ).limit(1)
    )
    return result.scalar_one_or_none()
