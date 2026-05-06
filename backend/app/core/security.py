import base64
import os
from cryptography.hazmat.primitives.ciphers.aead import AESGCM
from cryptography.hazmat.primitives import hashes
from cryptography.hazmat.primitives.kdf.pbkdf2 import PBKDF2HMAC
import bcrypt
from jose import jwt, JWTError
from datetime import datetime, timedelta, timezone
from ..config import get_settings

settings = get_settings()


def _get_aes_key() -> bytes:
    key = settings.encryption_key.encode()
    if len(key) >= 32:
        return key[:32]
    # Derive a 32-byte key if shorter
    kdf = PBKDF2HMAC(algorithm=hashes.SHA256(), length=32, salt=b"moneytracker", iterations=100000)
    return kdf.derive(key)


def encrypt_token(plaintext: str) -> bytes:
    """AES-256-GCM encrypt a string. Returns nonce+ciphertext as bytes."""
    key = _get_aes_key()
    aesgcm = AESGCM(key)
    nonce = os.urandom(12)
    ciphertext = aesgcm.encrypt(nonce, plaintext.encode(), None)
    return nonce + ciphertext


def decrypt_token(data: bytes) -> str:
    """Decrypt AES-256-GCM bytes back to string."""
    key = _get_aes_key()
    aesgcm = AESGCM(key)
    nonce, ciphertext = data[:12], data[12:]
    return aesgcm.decrypt(nonce, ciphertext, None).decode()


def hash_pin(pin: str) -> str:
    return bcrypt.hashpw(pin.encode(), bcrypt.gensalt(rounds=12)).decode()


def verify_pin(pin: str, hashed: str) -> bool:
    return bcrypt.checkpw(pin.encode(), hashed.encode())


def create_access_token(data: dict, expires_delta: timedelta | None = None) -> str:
    to_encode = data.copy()
    expire = datetime.now(timezone.utc) + (expires_delta or timedelta(minutes=settings.access_token_expire_minutes))
    to_encode["exp"] = expire
    return jwt.encode(to_encode, settings.secret_key, algorithm=settings.algorithm)


def decode_access_token(token: str) -> dict | None:
    try:
        return jwt.decode(token, settings.secret_key, algorithms=[settings.algorithm])
    except JWTError:
        return None
