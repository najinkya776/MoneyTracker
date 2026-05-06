from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, or_
from pydantic import BaseModel, Field
from uuid import UUID
from datetime import datetime, timezone
from typing import Optional
from ...core.database import get_db
from ...models.category import Category
from ...models.user import User
from ..deps import get_current_user

router = APIRouter(prefix="/categories", tags=["categories"])


class CategoryCreate(BaseModel):
    name: str = Field(..., min_length=1, max_length=128)
    icon: str = Field(default="category", max_length=64)
    color: str = Field(default="#6C63FF", max_length=16)
    type: str = Field(..., pattern="^(expense|income|transfer)$")
    parent_id: Optional[UUID] = None


class CategoryResponse(BaseModel):
    id: UUID
    user_id: Optional[UUID]
    name: str
    icon: str
    color: str
    parent_id: Optional[UUID]
    type: str
    is_system: bool
    created_at: datetime

    model_config = {"from_attributes": True}


@router.get("", response_model=list[CategoryResponse])
async def list_categories(
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    result = await db.execute(
        select(Category).where(
            or_(Category.is_system == True, Category.user_id == current_user.id)
        ).order_by(Category.name)
    )
    return result.scalars().all()


@router.post("", response_model=CategoryResponse, status_code=status.HTTP_201_CREATED)
async def create_category(
    data: CategoryCreate,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    cat = Category(
        user_id=current_user.id,
        name=data.name,
        icon=data.icon,
        color=data.color,
        type=data.type,
        parent_id=data.parent_id,
        is_system=False,
    )
    db.add(cat)
    await db.flush()
    return cat
