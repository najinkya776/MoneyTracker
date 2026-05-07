from pydantic import BaseModel
from datetime import datetime
from uuid import UUID
from typing import Optional


class GmailAuthUrlResponse(BaseModel):
    auth_url: str
    state: str


class GmailTokenExchangeRequest(BaseModel):
    code: str
    redirect_uri: str


class GmailStatusResponse(BaseModel):
    connected: bool
    email: Optional[str] = None


class ParsedTransactionItem(BaseModel):
    source_ref: str
    amount: float
    type: str
    merchant: Optional[str]
    description: str
    date: datetime
    bank: Optional[str]
    suggested_category: Optional[str]
    confidence: float
    account_id: UUID
    transaction_id: UUID


class GmailSyncResponse(BaseModel):
    imported: int
    skipped: int
    transactions: list[ParsedTransactionItem]


class SmsParseBatchRequest(BaseModel):
    messages: list[dict]  # [{body, address, date_ms}]
    account_id: UUID


class SmsParseBatchResponse(BaseModel):
    imported: int
    skipped: int
    transactions: list[ParsedTransactionItem]


class CategorizeRequest(BaseModel):
    merchant: str
    description: str = ""


class CategorizeResponse(BaseModel):
    category: str
    confidence: float


class BatchCategorizeRequest(BaseModel):
    items: list[CategorizeRequest]


class BatchCategorizeResponse(BaseModel):
    results: list[dict]
