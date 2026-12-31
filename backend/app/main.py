import json
import math
import os
from contextlib import asynccontextmanager
from datetime import datetime, timezone

from fastapi import Depends, FastAPI, HTTPException, status
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.ai import (
    AI_API_KEY,
    AI_MODEL,
    AiError,
    AiUnavailable,
    complete,
    complete_json,
    embed,
)
from app.composio import (
    COMPOSIO_API_KEY,
    TOOL_CATALOG,
    ComposioError,
    execute_tool,
    list_connected_accounts,
)
from app.config import WEB_ORIGIN
from app.db import Base, engine, get_db
from app.mail.imap_client import MailboxConnection
from app.mail.smtp_client import test_smtp
from app.models import (
    AgentAction,
    Mailbox,
    Memory,
    Message,
    Permission,
    Thread,
    User,
    utcnow,
)
from app.schemas import (
    AgentExecuteOut,
    AiStatusOut,
    AgentIn,
    AgentPreviewOut,
    AnalyzeInboxIn,
    ChatIn,
    ComposeIn,
    DraftReplyIn,
    InsightOut,
    LoginIn,
    MailboxIn,
    MailboxOut,
    MemoryIn,
    MemoryOut,
    ReplyIn,
    SearchIn,
    SignupIn,
    ThreadIdIn,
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


def _thread_text(thread: Thread, db: Session) -> str:
    messages = db.scalars(
        select(Message)
        .where(Message.thread_id == thread.id)
        .order_by(Message.sent_at.asc(), Message.id.asc())
    ).all()
    lines = [
        f"From: {thread.from_name or thread.from_email or 'Unknown'} "
        f"<{thread.from_email or ''}>",
        f"Subject: {thread.subject or '(no subject)'}",
        "",
    ]
    for message in messages[:25]:
        sender = "Me" if message.is_me else (message.from_name or message.from_email or "Unknown")
        body = (message.body_text or "").strip()
        lines.append(f"{sender}: {body}")
    return "\n\n".join(lines)[:18000]


def _insight_out(thread: Thread, data: dict) -> InsightOut:
    priority = str(data.get("priority") or "normal").lower()
    if priority not in {"low", "normal", "high", "urgent"}:
        priority = "normal"
    meeting = data.get("meeting")
    if not isinstance(meeting, dict):
        meeting = None
    action_items = data.get("actionItems") or data.get("action_items") or []
    key_points = data.get("keyPoints") or data.get("key_points") or []
    if not isinstance(action_items, list):
        action_items = [action_items]
    if not isinstance(key_points, list):
        key_points = [key_points]
    return InsightOut(
        thread_id=thread.id,
        subject=thread.subject or "(no subject)",
        from_name=thread.from_name,
        summary=str(data.get("summary") or "").strip(),
        priority=priority,
        action_items=[str(item) for item in action_items],
        key_points=[str(item) for item in key_points],
        meeting=meeting,
        spam=bool(data.get("spam")),
        spam_reason=str(data.get("spamReason") or data.get("spam_reason") or "").strip(),
    )


def _analysis_messages(text: str) -> list[dict[str, str]]:
    return [
        {
            "role": "system",
            "content": (
                "You are Millo, an email intelligence layer. Read the thread "
                "and return one JSON object only, no markdown and no commentary.\n\n"
                "Use these exact keys:\n"
                '{"summary": "short plain-language summary", '
                '"priority": "low" | "normal" | "high" | "urgent", '
                '"actionItems": ["..."], "keyPoints": ["..."], '
                '"meeting": null or {"title":"","when":"","attendees":[],"notes":""}, '
                '"spam": false, "spamReason": ""}\n\n'
                "Rules: do not invent dates, people, or commitments. "
                "Action items should be concrete and short. "
                "A meeting is present only when the email asks to schedule, "
                "confirms a meeting, or names a date/time and attendees. "
                "Mark spam only for obvious phishing, malware, or bulk unwanted mail. "
                "Keep summary under 400 characters."
            ),
        },
        {"role": "user", "content": text},
    ]


def _reply_messages(text: str, instructions: str) -> list[dict[str, str]]:
    extra = f"\nUser instructions: {instructions.strip()}" if instructions.strip() else ""
    return [
        {
            "role": "system",
            "content": (
                "You are Millo, an email assistant. Write a concise, natural "
                "reply in plain text. Do not include a subject line, greeting "
                "signature, or commentary. Do not invent facts. If the thread "
                "needs information that is missing, ask one short question. "
                "Return only the reply body."
            ),
        },
        {"role": "user", "content": f"Write a reply to this thread.{extra}\n\n{text}"},
    ]


def _compose_messages(instructions: str, recipient: str, subject: str) -> list[dict[str, str]]:
    parts = [f"Instructions: {instructions.strip()}"]
    if recipient.strip():
        parts.append(f"Recipient: {recipient.strip()}")
    if subject.strip():
        parts.append(f"Subject: {subject.strip()}")
    return [
        {
            "role": "system",
            "content": (
                "You are Millo, an email writing assistant. Return one JSON "
                "object only: {\"subject\":\"...\",\"body\":\"...\"}. "
                "Write a clear, concise email. Do not invent facts. "
                "If the subject is not provided, create a useful one."
            ),
        },
        {"role": "user", "content": "\n".join(parts)},
    ]


def _cosine(a: list[float], b: list[float]) -> float:
    length = min(len(a), len(b))
    if length == 0:
        return 0.0
    dot = sum(a[i] * b[i] for i in range(length))
    norm_a = math.sqrt(sum(value * value for value in a[:length]))
    norm_b = math.sqrt(sum(value * value for value in b[:length]))
    if norm_a == 0 or norm_b == 0:
        return 0.0
    return dot / (norm_a * norm_b)


def _permission_allowed(db: Session, user: User, tool_slug: str) -> bool:
    permission = db.scalar(
        select(Permission).where(
            Permission.user_id == user.id, Permission.tool_slug == tool_slug
        )
    )
    return True if permission is None else permission.allowed


def _log_action(
    db: Session,
    user: User,
    tool_slug: str,
    arguments: dict,
    output: dict,
) -> None:
    db.add(
        AgentAction(
            user_id=user.id,
            tool_slug=tool_slug,
            input_json=json.dumps(arguments, default=str),
            output_json=json.dumps(output, default=str),
        )
    )
    db.commit()


@app.get("/api/ai/status", response_model=AiStatusOut)
def ai_status(
    db: Session = Depends(get_db), user: User = Depends(get_current_user)
):
    try:
        accounts = list_connected_accounts()
    except ComposioError:
        accounts = []
    return AiStatusOut(
        ai_configured=bool(AI_API_KEY),
        ai_model=AI_MODEL,
        composio_configured=bool(COMPOSIO_API_KEY),
        composio_accounts=len(accounts),
        tools=list(TOOL_CATALOG),
    )


@app.get("/api/ai/composio/accounts")
def composio_accounts(
    db: Session = Depends(get_db), user: User = Depends(get_current_user)
):
    try:
        return {"accounts": list_connected_accounts()}
    except ComposioError as exc:
        raise HTTPException(status_code=502, detail=str(exc)) from exc


@app.post("/api/ai/analyze-inbox")
def analyze_inbox(
    payload: AnalyzeInboxIn,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    mailbox = db.scalar(select(Mailbox).where(Mailbox.user_id == user.id))
    if mailbox is None:
        raise HTTPException(status_code=404, detail="No mailbox connected.")
    threads = db.scalars(
        select(Thread)
        .where(Thread.mailbox_id == mailbox.id)
        .order_by(Thread.last_message_at.desc())
        .limit(min(payload.limit, 50))
    ).all()
    items: list[InsightOut] = []
    for thread in threads:
        try:
            data = complete_json(_analysis_messages(_thread_text(thread, db)))
        except (AiError, AiUnavailable) as exc:
            raise HTTPException(status_code=502, detail=str(exc)) from exc
        items.append(_insight_out(thread, data))
    return {"items": items}


@app.post("/api/ai/analyze-thread")
def analyze_thread(
    payload: ThreadIdIn,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    thread, _mailbox = _get_thread(db, user, payload.thread_id)
    try:
        data = complete_json(_analysis_messages(_thread_text(thread, db)))
    except (AiError, AiUnavailable) as exc:
        raise HTTPException(status_code=502, detail=str(exc)) from exc
    return _insight_out(thread, data)


@app.post("/api/ai/reply")
def ai_reply(
    payload: DraftReplyIn,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    thread, _mailbox = _get_thread(db, user, payload.thread_id)
    try:
        body = complete(
            _reply_messages(_thread_text(thread, db), payload.instructions)
        )
    except (AiError, AiUnavailable) as exc:
        raise HTTPException(status_code=502, detail=str(exc)) from exc
    return {"body": body}


@app.post("/api/ai/chat")
def ai_chat(
    payload: ChatIn,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    try:
        reply = complete(
            [
                {
                    "role": "system",
                    "content": (
                        "You are Millo, a concise email assistant. Answer in "
                        "plain text, keep it short, and do not invent email "
                        "details."
                    ),
                },
                {"role": "user", "content": payload.message},
            ]
        )
    except (AiError, AiUnavailable) as exc:
        raise HTTPException(status_code=502, detail=str(exc)) from exc
    return {"reply": reply}


@app.post("/api/ai/compose")
def ai_compose(
    payload: ComposeIn,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    try:
        data = complete_json(_compose_messages(
            payload.instructions, payload.recipient, payload.subject
        ))
    except (AiError, AiUnavailable) as exc:
        raise HTTPException(status_code=502, detail=str(exc)) from exc
    return {
        "subject": str(data.get("subject") or "").strip(),
        "body": str(data.get("body") or "").strip(),
    }


@app.post("/api/ai/search")
def ai_search(
    payload: SearchIn,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    mailbox = db.scalar(select(Mailbox).where(Mailbox.user_id == user.id))
    if mailbox is None:
        raise HTTPException(status_code=404, detail="No mailbox connected.")
    threads = db.scalars(
        select(Thread)
        .where(Thread.mailbox_id == mailbox.id)
        .order_by(Thread.last_message_at.desc())
        .limit(200)
    ).all()
    if not threads:
        return {"results": []}

    try:
        query_vector = embed(payload.query)
    except (AiError, AiUnavailable):
        needle = payload.query.strip().lower()
        scored = []
        for thread in threads:
            haystack = _thread_text(thread, db).lower()
            score = sum(
                1 for term in needle.split() if len(term) > 1 and term in haystack
            )
            if score:
                scored.append((thread, float(score), False))
        scored.sort(key=lambda item: item[1], reverse=True)
        return {
            "results": [
                {
                    "thread_id": thread.id,
                    "subject": thread.subject or "",
                    "score": round(score, 4),
                    "semantic": False,
                }
                for thread, score, _semantic in scored[: payload.limit]
            ]
        }

    scored = []
    for thread in threads:
        try:
            vector = embed(_thread_text(thread, db))
        except (AiError, AiUnavailable):
            continue
        score = _cosine(query_vector, vector)
        if score > 0:
            scored.append((thread, score, True))
    scored.sort(key=lambda item: item[1], reverse=True)
    return {
        "results": [
            {
                "thread_id": thread.id,
                "subject": thread.subject or "",
                "score": round(score, 4),
                "semantic": semantic,
            }
            for thread, score, semantic in scored[: payload.limit]
        ]
    }


@app.post("/api/ai/agent", response_model=AgentPreviewOut | AgentExecuteOut)
def ai_agent(
    payload: AgentIn,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    thread_text = ""
    if payload.thread_id is not None:
        thread, _mailbox = _get_thread(db, user, payload.thread_id)
        thread_text = _thread_text(thread, db)

    prompt = (
        "Choose one tool from the catalog that fulfills this request.\n"
        "Return JSON only: {\"tool\": \"<slug>\", \"arguments\": {...}}. "
        "If no tool is needed, return {\"tool\": \"none\", \"arguments\": {}}.\n"
        "Use only the listed tools. Do not invent IDs, names, or recipients.\n"
        f"Tools: {json.dumps(TOOL_CATALOG, indent=2)}\n\n"
        f"Request: {payload.prompt.strip()}"
    )
    if thread_text:
        prompt += f"\n\nThread context:\n{thread_text}"
    try:
        data = complete_json(
            [
                {
                    "role": "system",
                    "content": (
                        "You are Millo's email agent. You may only use the "
                        "Composio tools listed below. Sending or creating "
                        "external artifacts requires an explicit confirmation "
                        "from the user; when confirm is false, return the plan "
                        "without executing it."
                    ),
                },
                {"role": "user", "content": prompt},
            ]
        )
    except (AiError, AiUnavailable) as exc:
        raise HTTPException(status_code=502, detail=str(exc)) from exc

    tool = str(data.get("tool") or "none")
    arguments = data.get("arguments")
    if not isinstance(arguments, dict):
        arguments = {}
    if tool == "none" or not tool:
        raise HTTPException(status_code=422, detail="No action was needed.")
    if tool not in TOOL_CATALOG:
        raise HTTPException(status_code=422, detail=f"Unknown tool: {tool}")
    if not _permission_allowed(db, user, tool):
        raise HTTPException(status_code=403, detail=f"Permission denied for {tool}.")

    preview = AgentPreviewOut(
        tool=tool,
        arguments=arguments,
        message=f"Ready to run {tool} with {len(arguments)} argument(s).",
    )
    if not payload.confirm:
        return preview

    try:
        result = execute_tool(tool, arguments)
    except ComposioError as exc:
        raise HTTPException(status_code=502, detail=str(exc)) from exc
    _log_action(db, user, tool, arguments, result if isinstance(result, dict) else {"value": result})
    return AgentExecuteOut(
        status="executed",
        tool=tool,
        message="Action completed.",
        data=result if isinstance(result, dict) else {"value": result},
    )


@app.get("/api/ai/memory", response_model=list[MemoryOut])
def list_memory(
    db: Session = Depends(get_db), user: User = Depends(get_current_user)
):
    rows = db.scalars(
        select(Memory).where(Memory.user_id == user.id).order_by(Memory.key)
    ).all()
    return [
        MemoryOut(key=row.key, value=row.value, updated_at=row.updated_at)
        for row in rows
    ]


@app.post("/api/ai/memory", response_model=MemoryOut)
def upsert_memory(
    payload: MemoryIn,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    key = payload.key.strip().lower()
    row = db.scalar(
        select(Memory).where(Memory.user_id == user.id, Memory.key == key)
    )
    if row is None:
        row = Memory(user_id=user.id, key=key, value=payload.value)
        db.add(row)
    else:
        row.value = payload.value
        row.updated_at = utcnow()
    db.commit()
    db.refresh(row)
    return MemoryOut(key=row.key, value=row.value, updated_at=row.updated_at)


@app.delete("/api/ai/memory/{key}", status_code=204)
def delete_memory(
    key: str,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    row = db.scalar(
        select(Memory).where(Memory.user_id == user.id, Memory.key == key.lower())
    )
    if row is None:
        raise HTTPException(status_code=404, detail="Memory item not found.")
    db.delete(row)
    db.commit()
    return None