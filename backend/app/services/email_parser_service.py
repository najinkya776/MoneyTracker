import re
import logging
from datetime import datetime, timezone
from dataclasses import dataclass, field
from typing import Optional

try:
    from dateutil import parser as dateutil_parser
    _HAS_DATEUTIL = True
except ImportError:
    _HAS_DATEUTIL = False

logger = logging.getLogger(__name__)


@dataclass
class ParsedTransaction:
    amount: Optional[float] = None
    type: str = "debit"
    merchant: Optional[str] = None
    description: str = ""
    date: Optional[datetime] = None
    bank: Optional[str] = None
    account_last4: Optional[str] = None


# Each entry: bank name, subject/sender regex, list of body regexes
# Regex groups: (amount, type_word, [account_last4,] merchant)
_BANK_PATTERNS = [
    {
        "bank": "HDFC",
        "match_re": re.compile(r"HDFC", re.IGNORECASE),
        "patterns": [
            # "Rs.5,000.00 debited from HDFC Bank A/c XX1234 Info: SWIGGY"
            re.compile(
                r"(?:Rs\.?|INR)\s*([0-9,]+(?:\.[0-9]{2})?)\s+(debited|credited)"
                r".*?(?:a/?c|account)[:\s#]*(?:X+)?([0-9]{4})"
                r".*?(?:Info[:\s]+|at\s+|to\s+|for\s+)([A-Za-z0-9 \-/&]{2,50}?)(?:\.|,|\s+on\s+|\s+avl|\s+bal|$)",
                re.IGNORECASE | re.DOTALL,
            ),
            # minimal fallback
            re.compile(
                r"(?:Rs\.?|INR)\s*([0-9,]+(?:\.[0-9]{2})?)\s+(debited|credited)",
                re.IGNORECASE,
            ),
        ],
    },
    {
        "bank": "ICICI",
        "match_re": re.compile(r"ICICI", re.IGNORECASE),
        "patterns": [
            re.compile(
                r"Rs\.?\s*([0-9,]+(?:\.[0-9]{2})?)\s+(debited|credited)\s+from\s+(?:a/?c|account)\s+(?:X+)?([0-9]+)"
                r".*?(?:at|to)\s+([A-Za-z0-9 \-/&]{2,50}?)(?:\.|,|\s+on\s+|\s+avl|\s+bal|$)",
                re.IGNORECASE | re.DOTALL,
            ),
            re.compile(
                r"Rs\.?\s*([0-9,]+(?:\.[0-9]{2})?)\s+(debited|credited)",
                re.IGNORECASE,
            ),
        ],
    },
    {
        "bank": "SBI",
        "match_re": re.compile(r"SBI|State Bank", re.IGNORECASE),
        "patterns": [
            re.compile(
                r"(?:INR|Rs\.?)\s*([0-9,]+(?:\.[0-9]{2})?)\s+(debited|credited)"
                r".*?(?:a/?c|account)[:\s]*(?:X+)?([0-9]{4,})"
                r".*?(?:at|to|for)\s+([A-Za-z0-9 \-/&]{2,50}?)(?:\.|,|\s+on\s+|\s+ref|$)",
                re.IGNORECASE | re.DOTALL,
            ),
            re.compile(
                r"(?:INR|Rs\.?)\s*([0-9,]+(?:\.[0-9]{2})?)\s+(debited|credited)",
                re.IGNORECASE,
            ),
        ],
    },
    {
        "bank": "Axis",
        "match_re": re.compile(r"Axis Bank", re.IGNORECASE),
        "patterns": [
            re.compile(
                r"(?:Rs\.?|INR)\s*([0-9,]+(?:\.[0-9]{2})?)\s+(?:has been\s+)?(debited|credited)"
                r".*?(?:a/?c|account)[:\s#]*(?:X+)?([0-9]+)"
                r".*?(?:at|to)\s+([A-Za-z0-9 \-/&]{2,50}?)(?:\.|,|\s+on\s+|$)",
                re.IGNORECASE | re.DOTALL,
            ),
            re.compile(
                r"(?:Rs\.?|INR)\s*([0-9,]+(?:\.[0-9]{2})?)\s+(debited|credited)",
                re.IGNORECASE,
            ),
        ],
    },
    {
        "bank": "Kotak",
        "match_re": re.compile(r"Kotak", re.IGNORECASE),
        "patterns": [
            re.compile(
                r"(?:INR|Rs\.?)\s*([0-9,]+(?:\.[0-9]{2})?)\s+(?:has been\s+)?(debited|credited)"
                r".*?account\s*(?:X+)?([0-9]{4})"
                r".*?(?:at|to|for)\s+([A-Za-z0-9 \-/&]{2,50}?)(?:\.|,|\s+on\s+|$)",
                re.IGNORECASE | re.DOTALL,
            ),
            re.compile(
                r"(?:INR|Rs\.?)\s*([0-9,]+(?:\.[0-9]{2})?)\s+(debited|credited)",
                re.IGNORECASE,
            ),
        ],
    },
    {
        "bank": "Paytm",
        "match_re": re.compile(r"Paytm", re.IGNORECASE),
        "patterns": [
            re.compile(
                r"Rs\.?\s*([0-9,]+(?:\.[0-9]{2})?)\s+(paid to|received from)\s+([A-Za-z0-9 \-/&]{2,50}?)(?:\.|,|\s+on\s+|$)",
                re.IGNORECASE | re.DOTALL,
            ),
            re.compile(
                r"Rs\.?\s*([0-9,]+(?:\.[0-9]{2})?)\s+(debited|credited)",
                re.IGNORECASE,
            ),
        ],
    },
    {
        "bank": "GPay",
        "match_re": re.compile(r"Google Pay|PhonePe|BHIM|phonepe", re.IGNORECASE),
        "patterns": [
            re.compile(
                r"[₹Rs\.]+\s*([0-9,]+(?:\.[0-9]{2})?)\s+(?:sent|paid|debited|transferred)\s+(?:to|from)\s+([A-Za-z0-9 \-/&]{2,50}?)(?:\.|,|\s+on\s+|$)",
                re.IGNORECASE | re.DOTALL,
            ),
            re.compile(
                r"[₹Rs\.]+\s*([0-9,]+(?:\.[0-9]{2})?)\s+(sent|received|debited|credited)",
                re.IGNORECASE,
            ),
        ],
    },
]

_GENERIC_PATTERN = re.compile(
    r"(?:INR|Rs\.?|₹)\s*([0-9,]+(?:\.[0-9]{2})?)\s+(debited|credited|paid|received)",
    re.IGNORECASE,
)

_CREDIT_WORDS = {"credit", "credited", "received", "deposited", "received from"}


def _parse_amount(raw: str) -> float:
    return float(raw.replace(",", ""))


def _is_credit(word: str) -> bool:
    return word.lower() in _CREDIT_WORDS


def _parse_date(email: dict) -> Optional[datetime]:
    if _HAS_DATEUTIL:
        raw = email.get("date", "")
        if raw:
            try:
                return dateutil_parser.parse(raw).astimezone(timezone.utc).replace(tzinfo=timezone.utc)
            except Exception:
                pass
    ts = email.get("internal_date", 0)
    if ts:
        return datetime.fromtimestamp(ts / 1000, tz=timezone.utc)
    return datetime.now(timezone.utc)


def parse_email(email: dict) -> Optional[ParsedTransaction]:
    text = f"{email.get('subject', '')} {email.get('body', '')}"
    sender = email.get("from", "")
    result = ParsedTransaction(
        description=email.get("subject", "")[:255],
        date=_parse_date(email),
    )

    for cfg in _BANK_PATTERNS:
        if not cfg["match_re"].search(text) and not cfg["match_re"].search(sender):
            continue
        result.bank = cfg["bank"]
        for pattern in cfg["patterns"]:
            m = pattern.search(text)
            if not m:
                continue
            groups = m.groups()
            if not groups:
                continue
            try:
                result.amount = _parse_amount(groups[0])
            except (ValueError, IndexError):
                continue
            if len(groups) >= 2:
                result.type = "credit" if _is_credit(groups[1]) else "debit"
            if len(groups) == 3:
                # (amount, type, merchant) — Paytm / GPay style
                result.merchant = groups[2].strip()[:255] if groups[2] else None
            elif len(groups) >= 4:
                # (amount, type, account_last4, merchant)
                result.account_last4 = groups[2]
                result.merchant = groups[3].strip()[:255] if groups[3] else None
            if result.amount and result.amount > 0:
                return result

    # Generic fallback
    m = _GENERIC_PATTERN.search(text)
    if m:
        try:
            result.amount = _parse_amount(m.group(1))
            result.type = "credit" if _is_credit(m.group(2)) else "debit"
            result.bank = "Unknown"
            return result
        except ValueError:
            pass

    return None


def parse_sms(sms_body: str, sms_address: str = "") -> Optional[ParsedTransaction]:
    """Parse a bank SMS alert. Reuses the same patterns as email."""
    fake_email = {
        "subject": sms_body[:80],
        "body": sms_body,
        "from": sms_address,
        "date": "",
        "internal_date": 0,
    }
    return parse_email(fake_email)
