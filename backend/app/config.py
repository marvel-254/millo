import os
import secrets

from cryptography.fernet import Fernet

APP_ENV = os.getenv("APP_ENV", "development").lower()

DATABASE_URL = os.getenv("DATABASE_URL", "sqlite:///./millo.db")
JWT_EXPIRE_DAYS = int(os.getenv("JWT_EXPIRE_DAYS", "7"))

JWT_SECRET = os.getenv("JWT_SECRET")
MAIL_ENCRYPTION_KEY = os.getenv("MAIL_ENCRYPTION_KEY")

if APP_ENV == "production":
    if not JWT_SECRET:
        raise RuntimeError("JWT_SECRET must be set in production")
    if not MAIL_ENCRYPTION_KEY:
        raise RuntimeError("MAIL_ENCRYPTION_KEY must be set in production")
else:
    # Development defaults keep local runs frictionless. Tokens and encrypted
    # mailbox passwords are not portable across restarts with these values.
    JWT_SECRET = JWT_SECRET or secrets.token_hex(32)
    if not MAIL_ENCRYPTION_KEY:
        MAIL_ENCRYPTION_KEY = Fernet.generate_key().decode()

FERNET = Fernet(MAIL_ENCRYPTION_KEY.encode())

WEB_ORIGIN = os.getenv("WEB_ORIGIN", "*")