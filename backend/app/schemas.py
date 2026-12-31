import re
from datetime import datetime
from typing import Any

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


class InsightOut(BaseModel):
    thread_id: int
    subject: str
    from_name: str | None
    summary: str
    priority: str
    action_items: list[str]
    key_points: list[str]
    meeting: dict[str, Any] | None = None
    spam: bool
    spam_reason: str


class AnalyzeInboxIn(BaseModel):
    limit: int = Field(default=20, ge=1, le=50)


class ThreadIdIn(BaseModel):
    thread_id: int


class DraftReplyIn(BaseModel):
    thread_id: int
    instructions: str = Field(default="", max_length=2000)


class ChatIn(BaseModel):
    message: str = Field(..., min_length=1, max_length=20000)


class ComposeIn(BaseModel):
    instructions: str = Field(..., min_length=1, max_length=20000)
    recipient: str = Field(default="", max_length=254)
    subject: str = Field(default="", max_length=500)


class SearchIn(BaseModel):
    query: str = Field(..., min_length=1, max_length=2000)
    limit: int = Field(default=10, ge=1, le=50)


class AgentIn(BaseModel):
    prompt: str = Field(..., min_length=1, max_length=20000)
    thread_id: int | None = None
    confirm: bool = False


class AgentPreviewOut(BaseModel):
    tool: str
    arguments: dict[str, Any]
    message: str


class AgentExecuteOut(BaseModel):
    status: str
    tool: str
    message: str
    data: dict[str, Any] | None = None


class MemoryIn(BaseModel):
    key: str = Field(..., min_length=1, max_length=100)
    value: str = Field(default="", max_length=20000)


class MemoryOut(BaseModel):
    key: str
    value: str
    updated_at: datetime


class AiStatusOut(BaseModel):
    ai_configured: bool
    ai_model: str
    composio_configured: bool
    composio_accounts: int
    tools: list[str]