from pydantic import BaseModel
from datetime import datetime
from uuid import UUID
from typing import Optional


class AccountSyncItem(BaseModel):
    id: UUID
    name: str
    type: str
    institution: Optional[str] = None
    currency: str = "INR"
    current_balance: float = 0
    color: str = "#6C63FF"
    icon: str = "account_balance"
    is_active: bool = True
    created_at: datetime


class CategorySyncItem(BaseModel):
    id: UUID
    name: str
    icon: str = "category"
    color: str = "#6C63FF"
    type: str
    is_system: bool = False
    created_at: datetime


class TransactionSyncItem(BaseModel):
    id: UUID
    account_id: UUID
    category_id: Optional[UUID] = None
    type: str
    amount: float
    currency: str = "INR"
    description: str
    merchant: Optional[str] = None
    source: str = "manual"
    source_ref: Optional[str] = None
    notes: Optional[str] = None
    is_recurring: bool = False
    is_deleted: bool = False
    transaction_date: datetime
    created_at: datetime


class SyncRequest(BaseModel):
    accounts: list[AccountSyncItem] = []
    categories: list[CategorySyncItem] = []
    transactions: list[TransactionSyncItem] = []


class SyncResponse(BaseModel):
    synced_accounts: int = 0
    synced_categories: int = 0
    synced_transactions: int = 0
    errors: list[str] = []
