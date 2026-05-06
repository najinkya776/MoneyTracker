from pydantic import BaseModel, Field
from datetime import datetime
from uuid import UUID
from typing import Optional


class AccountCreate(BaseModel):
    name: str = Field(..., min_length=1, max_length=255)
    type: str = Field(..., pattern="^(bank|credit_card|cash|wallet)$")
    institution: Optional[str] = Field(None, max_length=255)
    currency: str = Field(default="INR", max_length=3)
    current_balance: float = Field(default=0)
    color: str = Field(default="#6C63FF", max_length=16)
    icon: str = Field(default="account_balance", max_length=64)


class AccountUpdate(BaseModel):
    name: Optional[str] = Field(None, max_length=255)
    institution: Optional[str] = Field(None, max_length=255)
    color: Optional[str] = Field(None, max_length=16)
    icon: Optional[str] = Field(None, max_length=64)


class AccountResponse(BaseModel):
    id: UUID
    user_id: UUID
    name: str
    type: str
    institution: Optional[str]
    currency: str
    current_balance: float
    color: str
    icon: str
    is_active: bool
    created_at: datetime

    model_config = {"from_attributes": True}
