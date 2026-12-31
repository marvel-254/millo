import os
from contextlib import asynccontextmanager
from datetime import datetime, timezone

from fastapi import Depends, FastAPI, HTTPException, status
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.config import WEB_ORIGIN
from app.db import Base, engine, get_db
from app.mail.imap_client import MailboxConnection
from app.mail.smtp_client import test_smtp
from app.models import Mailbox, Message, Thread, User, utcnow
from app.schemas import (
    LoginIn,
    MailboxIn,
    MailboxOut,
    ReplyIn,
    SignupIn,
    SyncOut,
    ThreadDetail,
    ThreadOut,
    TokenOut,
    UserOut,
)
from app.security import (
    create_access_token,
    get_current_user,
    hash_password,
    verify_password,
)
from app.services.mail_sync import mark_thread_read, reply_to_thread, sync_mailbox, test_mailbox


def _display_time(value: datetime) -> str:
    now = datetime.now(timezone.utc).replace(tzinfo=None)
    delta = now - value
    if delta.days == 0:
        return value.strftime("%H:%M")
    if delta.days == 1:
        return "Yesterday"
    if delta.days < 7:
        return value.strftime("%a")
    return value.strftime("%b %-d" if os.name != "nt" else "%b %d")


def _thread_out(thread: Thread) -> ThreadOut:
    return ThreadOut(
        id=thread.id,
        subject=thread.subject or "(no subject)",
        from_name=thread.from_name,
        from_email=thread.from_email,
        snippet=thread.snippet or "",
        time=_display_time(thread.last_message_at),
        unread=not thread.is_read,
        has_attachments=thread.has_attachments,
        last_message_at=thread.last_message_at,
    )


def _message_out(message: Message) -> dict:
    return {
        "id": message.id,
        "body": message.body_text,
        "from_name": message.from_name,
        "from_email": message.from_email,
        "time": _display_time(message.sent_at),
        "sent_at": message.sent_at,
        "from_me": message.is_me,
        "has_attachments": message.has_attachments,
    }


def _user_out(user: User) -> UserOut:
    return UserOut(id=user.id, email=user.email)


def _get_mailbox(db: Session, user: User, mailbox_id: int) -> Mailbox:
    mailbox = db.get(Mailbox, mailbox_id)
    if mailbox is None or mailbox.user_id != user.id:
        raise HTTPException(status_code=404, detail="Mailbox not found")
    return mailbox


def _get_thread(db: Session, user: User, thread_id: int) -> tuple[Thread, Mailbox]:
    thread = db.get(Thread, thread_id)
    if thread is None:
        raise HTTPException(status_code=404, detail="Thread not found")
    mailbox = db.get(Mailbox, thread.mailbox_id)
    if mailbox is None or mailbox.user_id != user.id:
        raise HTTPException(status_code=404, detail="Thread not found")
    return thread, mailbox


@asynccontextmanager
async def lifespan(app: FastAPI):
    Base.metadata.create_all(bind=engine)
    yield


app = FastAPI(title="Millo API", version="0.1.0", lifespan=lifespan)
app.add_middleware(
    CORSMiddleware,
    allow_origins=[WEB_ORIGIN],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.get("/api/health")
def health():
    return {"status": "ok"}


@app.post("/api/auth/signup", response_model=TokenOut)
def signup(payload: SignupIn, db: Session = Depends(get_db)):
    email = payload.email.strip().lower()
    if "@" not in email or "." not in email.split("@")[-1]:
        raise HTTPException(status_code=422, detail="Enter a valid email address.")
    existing = db.scalar(select(User).where(User.email == email))
    if existing:
        raise HTTPException(status_code=409, detail="Account already exists.")
    user = User(email=email, password_hash=hash_password(payload.password))
    db.add(user)
    db.commit()
    db.refresh(user)
    return TokenOut(
        token=create_access_token(user.id, user.email),
        user=_user_out(user),
    )


@app.post("/api/auth/login", response_model=TokenOut)
def login(payload: LoginIn, db: Session = Depends(get_db)):
    email = payload.email.strip().lower()
    user = db.scalar(select(User).where(User.email == email))
    if user is None or not verify_password(payload.password, user.password_hash):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Email or password is incorrect.",
        )
    return TokenOut(
        token=create_access_token(user.id, user.email),
        user=_user_out(user),
    )


@app.get("/api/auth/me", response_model=UserOut)
def me(user: User = Depends(get_current_user)):
    return _user_out(user)


@app.post("/api/mailboxes", response_model=MailboxOut, status_code=201)
def connect_mailbox(payload: MailboxIn, db: Session = Depends(get_db), user: User = Depends(get_current_user)):
    existing = db.scalar(select(Mailbox).where(Mailbox.user_id == user.id))
    if existing is not None:
        raise HTTPException(status_code=409, detail="This account already has a mailbox connected.")

    mailbox = Mailbox(
        user_id=user.id,
        imap_host=payload.imap_host.strip(),
        imap_port=payload.imap_port,
        imap_username=payload.imap_username.strip(),
        imap_password_enc=None,  # set below
        imap_ssl=payload.imap_ssl,
        folder=payload.folder.strip() or "INBOX",
        smtp_host=payload.smtp_host.strip(),
        smtp_port=payload.smtp_port,
        smtp_username=payload.smtp_username.strip(),
        smtp_password_enc=None,
        smtp_ssl=payload.smtp_ssl,
        smtp_starttls=payload.smtp_starttls,
    )
    from app.security import encrypt_secret

    mailbox.imap_password_enc = encrypt_secret(payload.imap_password)
    mailbox.smtp_password_enc = encrypt_secret(payload.smtp_password)

    try:
        test_mailbox(db, mailbox)
    except Exception as exc:
        raise HTTPException(
            status_code=400,
            detail=f"Mailbox connection failed: {exc}",
        ) from exc

    db.add(mailbox)
    db.commit()
    db.refresh(mailbox)
    return _mailbox_out(mailbox)


def _mailbox_out(mailbox: Mailbox) -> MailboxOut:
    return MailboxOut(
        id=mailbox.id,
        imap_host=mailbox.imap_host,
        imap_port=mailbox.imap_port,
        imap_username=mailbox.imap_username,
        folder=mailbox.folder,
        smtp_host=mailbox.smtp_host,
        smtp_port=mailbox.smtp_port,
        smtp_username=mailbox.smtp_username,
        last_synced_at=mailbox.last_synced_at,
    )


@app.get("/api/mailboxes", response_model=list[MailboxOut])
def list_mailboxes(db: Session = Depends(get_db), user: User = Depends(get_current_user)):
    mailboxes = db.scalars(select(Mailbox).where(Mailbox.user_id == user.id)).all()
    return [_mailbox_out(mailbox) for mailbox in mailboxes]


@app.post("/api/mailboxes/{mailbox_id}/sync", response_model=SyncOut)
def sync(mailbox_id: int, db: Session = Depends(get_db), user: User = Depends(get_current_user)):
    mailbox = _get_mailbox(db, user, mailbox_id)
    try:
        thread_count, new_messages = sync_mailbox(db, mailbox)
    except Exception as exc:
        raise HTTPException(
            status_code=status.HTTP_502_BAD_GATEWAY,
            detail=f"Could not sync mailbox: {exc}",
        ) from exc
    return SyncOut(threads=thread_count, new_messages=new_messages)


@app.get("/api/threads", response_model=list[ThreadOut])
def list_threads(
    q: str | None = None,
    limit: int = 100,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    mailbox = db.scalar(select(Mailbox).where(Mailbox.user_id == user.id))
    if mailbox is None:
        return []
    statement = (
        select(Thread)
        .where(Thread.mailbox_id == mailbox.id)
        .order_by(Thread.last_message_at.desc())
        .limit(max(1, min(limit, 200)))
    )
    if q and q.strip():
        needle = f"%{q.strip()}%"
        from sqlalchemy import or_

        statement = statement.where(
            or_(
                Thread.subject.ilike(needle),
                Thread.from_email.ilike(needle),
                Thread.from_name.ilike(needle),
                Thread.snippet.ilike(needle),
            )
        )
    threads = db.scalars(statement).all()
    return [_thread_out(thread) for thread in threads]


@app.get("/api/threads/{thread_id}", response_model=ThreadDetail)
def get_thread(thread_id: int, db: Session = Depends(get_db), user: User = Depends(get_current_user)):
    thread, _mailbox = _get_thread(db, user, thread_id)
    messages = db.scalars(
        select(Message).where(Message.thread_id == thread.id).order_by(Message.sent_at.asc(), Message.id.asc())
    ).all()
    return ThreadDetail(
        **_thread_out(thread).model_dump(),
        messages=[_message_out(message) for message in messages],
    )


@app.post("/api/threads/{thread_id}/read")
def read_thread(thread_id: int, db: Session = Depends(get_db), user: User = Depends(get_current_user)):
    thread, _mailbox = _get_thread(db, user, thread_id)
    try:
        mark_thread_read(db, thread)
    except Exception as exc:
        raise HTTPException(
            status_code=status.HTTP_502_BAD_GATEWAY,
            detail=f"Could not mark thread as read: {exc}",
        ) from exc
    return {"ok": True}


@app.post("/api/threads/{thread_id}/reply")
def reply(thread_id: int, payload: ReplyIn, db: Session = Depends(get_db), user: User = Depends(get_current_user)):
    thread, _mailbox = _get_thread(db, user, thread_id)
    try:
        sent = reply_to_thread(db, thread, payload.body.strip())
    except Exception as exc:
        raise HTTPException(
            status_code=status.HTTP_502_BAD_GATEWAY,
            detail=f"Could not send reply: {exc}",
        ) from exc
    return _message_out(sent)