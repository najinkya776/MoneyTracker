from fastapi import APIRouter
from .transactions import router as transactions_router
from .accounts import router as accounts_router
from .categories import router as categories_router
from .gmail import router as gmail_router
from .sync import router as sync_router

api_router = APIRouter()
api_router.include_router(transactions_router)
api_router.include_router(accounts_router)
api_router.include_router(categories_router)
api_router.include_router(gmail_router)
api_router.include_router(sync_router)
