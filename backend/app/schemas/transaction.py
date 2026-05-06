from pydantic import BaseModel, Field
from datetime import datetime
from uuid import UUID
from typing import Optional


class TransactionCreate(BaseModel):
    account_id: UUID
    category_id: Optional[UUID] = None
    type: str = Field(..., pattern="^(debit|credit|transfer)$")
    amount: float = Field(..., gt=0)
    currency: str = Field(default="INR", max_length=3)
    description: str = Field(..., min_length=1, max_length=512)
    merchant: Optional[str] = Field(None, max_length=255)
    source: str = Field(default="manual", pattern="^(manual|gmail|sms|receipt)$")
    notes: Optional[str] = None
    transaction_date: datetime


class TransactionUpdate(BaseModel):
    category_id: Optional[UUID] = None
    description: Optional[str] = Field(None, max_length=512)
    merchant: Optional[str] = Field(None, max_length=255)
    amount: Optional[float] = Field(None, gt=0)
    notes: Optional[str] = None
    transaction_date: Optional[datetime] = None


class TransactionResponse(BaseModel):
    id: UUID
    user_id: UUID
    account_id: UUID
    category_id: Optional[UUID]
    type: str
    amount: float
    currency: str
    description: str
    merchant: Optional[str]
    source: str
    notes: Optional[str]
    receipt_url: Optional[str]
    is_recurring: bool
    transaction_date: datetime
    created_at: datetime

    model_config = {"from_attributes": True}


class SummaryResponse(BaseModel):
    income: float
    expense: float
    savings: float
    period_start: datetime
    period_end: datetime
