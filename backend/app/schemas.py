import re
from datetime import datetime

from pydantic import BaseModel, Field

EMAIL_RE = re.compile(r"^[^@\s]+@[^@\s]+\.[^@\s]+$")


class UserOut(BaseModel):
    id: int
    email: str


class TokenOut(BaseModel):
    token: str
    user: UserOut


class SignupIn(BaseModel):
    email: str = Field(..., max_length=254)
    password: str = Field(..., min_length=8, max_length=128)


class LoginIn(BaseModel):
    email: str = Field(..., max_length=254)
    password: str = Field(..., min_length=1, max_length=128)


class MailboxIn(BaseModel):
    imap_host: str = Field(..., min_length=1, max_length=255)
    imap_port: int = Field(default=993, ge=1, le=65535)
    imap_username: str = Field(..., min_length=1, max_length=255)
    imap_password: str = Field(..., min_length=1, max_length=500)
    imap_ssl: bool = True
    folder: str = Field(default="INBOX", min_length=1, max_length=255)

    smtp_host: str = Field(..., min_length=1, max_length=255)
    smtp_port: int = Field(default=587, ge=1, le=65535)
    smtp_username: str = Field(..., min_length=1, max_length=255)
    smtp_password: str = Field(..., min_length=1, max_length=500)
    smtp_ssl: bool = False
    smtp_starttls: bool = True


class MailboxOut(BaseModel):
    id: int
    imap_host: str
    imap_port: int
    imap_username: str
    folder: str
    smtp_host: str
    smtp_port: int
    smtp_username: str
    last_synced_at: datetime | None = None


class SyncOut(BaseModel):
    threads: int
    new_messages: int


class ThreadOut(BaseModel):
    id: int
    subject: str
    from_name: str | None
    from_email: str | None
    snippet: str
    time: str
    unread: bool
    has_attachments: bool
    last_message_at: datetime


class MessageOut(BaseModel):
    id: int
    body: str
    from_name: str | None
    from_email: str | None
    time: str
    sent_at: datetime
    from_me: bool
    has_attachments: bool


class ThreadDetail(ThreadOut):
    messages: list[MessageOut]


class ReplyIn(BaseModel):
    body: str = Field(..., min_length=1, max_length=50000)