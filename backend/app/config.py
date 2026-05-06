from pydantic_settings import BaseSettings
from functools import lru_cache


class Settings(BaseSettings):
    app_name: str = "MoneyTracker API"
    debug: bool = False
    api_v1_prefix: str = "/api/v1"

    # Database
    database_url: str = "postgresql+asyncpg://postgres:password@localhost:5432/money_tracker"

    # Firebase
    firebase_credentials_path: str = "firebase-credentials.json"
    firebase_project_id: str = ""

    # Security
    secret_key: str = "change-me-in-production-use-256-bit-random-key"
    algorithm: str = "HS256"
    access_token_expire_minutes: int = 60 * 24 * 7  # 7 days

    # Gmail OAuth2
    gmail_client_id: str = ""
    gmail_client_secret: str = ""
    gmail_redirect_uri: str = "http://localhost:8000/api/v1/gmail/callback"

    # Encryption key (AES-256 for Gmail tokens) — must be 32 bytes base64
    encryption_key: str = "change-me-must-be-exactly-32-bytes!!"

    # Redis (for Celery)
    redis_url: str = "redis://localhost:6379/0"

    # CORS
    cors_origins: list[str] = ["http://localhost:3000", "http://10.0.2.2:3000"]

    class Config:
        env_file = ".env"


@lru_cache
def get_settings() -> Settings:
    return Settings()
