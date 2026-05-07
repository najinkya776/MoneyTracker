import uuid
import logging
from datetime import datetime, timezone
from fastapi import APIRouter, Depends
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.dialects.postgresql import insert as pg_insert
from ...core.database import get_db
from ...models.account import Account
from ...models.category import Category
from ...models.transaction import Transaction
from ...models.user import User
from ..deps import get_current_user
from ...schemas.sync import SyncRequest, SyncResponse

router = APIRouter(prefix="/sync", tags=["sync"])
logger = logging.getLogger(__name__)


@router.post("", response_model=SyncResponse)
async def sync_data(
    body: SyncRequest,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    errors: list[str] = []
    synced_cats = 0
    synced_accs = 0
    synced_txns = 0

    # ── 1. Categories ────────────────────────────────────────────────────────
    for item in body.categories:
        try:
            stmt = pg_insert(Category).values(
                id=item.id,
                user_id=current_user.id,
                name=item.name,
                icon=item.icon,
                color=item.color,
                type=item.type,
                is_system=item.is_system,
                created_at=item.created_at,
            )
            stmt = stmt.on_conflict_do_update(
                index_elements=["id"],
                set_={"name": stmt.excluded.name, "color": stmt.excluded.color},
            )
            await db.execute(stmt)
            synced_cats += 1
        except Exception as exc:
            logger.warning("Category sync error %s: %s", item.id, exc)
            errors.append(f"category:{item.id}: {exc}")

    # ── 2. Accounts ──────────────────────────────────────────────────────────
    for item in body.accounts:
        try:
            stmt = pg_insert(Account).values(
                id=item.id,
                user_id=current_user.id,
                name=item.name,
                type=item.type,
                institution=item.institution,
                currency=item.currency,
                current_balance=item.current_balance,
                color=item.color,
                icon=item.icon,
                is_active=item.is_active,
                created_at=item.created_at,
            )
            stmt = stmt.on_conflict_do_update(
                index_elements=["id"],
                set_={
                    "name": stmt.excluded.name,
                    "current_balance": stmt.excluded.current_balance,
                    "color": stmt.excluded.color,
                    "is_active": stmt.excluded.is_active,
                },
            )
            await db.execute(stmt)
            synced_accs += 1
        except Exception as exc:
            logger.warning("Account sync error %s: %s", item.id, exc)
            errors.append(f"account:{item.id}: {exc}")

    # ── 3. Transactions ──────────────────────────────────────────────────────
    for item in body.transactions:
        try:
            stmt = pg_insert(Transaction).values(
                id=item.id,
                user_id=current_user.id,
                account_id=item.account_id,
                category_id=item.category_id,
                type=item.type,
                amount=float(item.amount),
                currency=item.currency,
                description=item.description,
                merchant=item.merchant,
                source=item.source,
                source_ref=item.source_ref,
                notes=item.notes,
                is_recurring=item.is_recurring,
                is_deleted=item.is_deleted,
                transaction_date=item.transaction_date,
                created_at=item.created_at,
            )
            stmt = stmt.on_conflict_do_update(
                index_elements=["id"],
                set_={
                    "category_id": stmt.excluded.category_id,
                    "amount": stmt.excluded.amount,
                    "description": stmt.excluded.description,
                    "merchant": stmt.excluded.merchant,
                    "notes": stmt.excluded.notes,
                    "is_deleted": stmt.excluded.is_deleted,
                    "transaction_date": stmt.excluded.transaction_date,
                },
            )
            await db.execute(stmt)
            synced_txns += 1
        except Exception as exc:
            logger.warning("Transaction sync error %s: %s", item.id, exc)
            errors.append(f"transaction:{item.id}: {exc}")

    await db.flush()
    return SyncResponse(
        synced_accounts=synced_accs,
        synced_categories=synced_cats,
        synced_transactions=synced_txns,
        errors=errors,
    )
