import json
from datetime import datetime, timezone

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.mail.imap_client import (
    MailboxConnection,
    fetch_recent,
    mark_seen,
    test_imap,
)
from app.mail.parse import ParsedMessage, parse_raw
from app.mail.smtp_client import send_reply, test_smtp
from app.models import Mailbox, Message, Thread, utcnow
from app.security import decrypt_secret


def connection_for(mailbox) -> MailboxConnection:
    return MailboxConnection(
        imap_host=mailbox.imap_host,
        imap_port=mailbox.imap_port,
        imap_username=mailbox.imap_username,
        imap_password=decrypt_secret(mailbox.imap_password_enc),
        imap_ssl=mailbox.imap_ssl,
        folder=mailbox.folder,
        smtp_host=mailbox.smtp_host,
        smtp_port=mailbox.smtp_port,
        smtp_username=mailbox.smtp_username,
        smtp_password=decrypt_secret(mailbox.smtp_password_enc),
        smtp_ssl=mailbox.smtp_ssl,
        smtp_starttls=mailbox.smtp_starttls,
    )


def _snippet(body: str, limit: int = 300) -> str:
    return " ".join(body.split())[:limit]


def _append_uid(thread: Thread, uid: str, uidvalidity: int, message_id: str | None) -> None:
    try:
        entries = json.loads(thread.uids_json or "[]")
    except json.JSONDecodeError:
        entries = []
    if not any(entry.get("uid") == uid for entry in entries):
        entries.append({"uid": uid, "uidvalidity": uidvalidity, "message_id": message_id})
    thread.uids_json = json.dumps(entries)


def _thread_for(
    db: Session,
    mailbox_id: int,
    parsed: ParsedMessage,
    dedupe_key: str,
    message_id_to_thread: dict[str, int],
) -> tuple[Thread, bool]:
    parent_id = parsed.in_reply_to
    if not parent_id and parsed.references:
        for reference in reversed(parsed.references):
            if reference in message_id_to_thread:
                parent_id = reference
                break

    if parent_id and parent_id in message_id_to_thread:
        thread = db.get(Thread, message_id_to_thread[parent_id])
        if thread is not None:
            return thread, False

    key = parsed.message_id or dedupe_key
    thread = Thread(
        mailbox_id=mailbox_id,
        key=key,
        subject=parsed.subject,
        from_name=parsed.from_name,
        from_email=parsed.from_email,
        to_email=parsed.to_email,
        snippet=_snippet(parsed.body_text),
        received_at=parsed.sent_at,
        last_message_at=parsed.sent_at,
        is_read=parsed.seen,
        has_attachments=parsed.has_attachments,
        uids_json=json.dumps([]),
    )
    db.add(thread)
    db.flush()
    if parsed.message_id:
        message_id_to_thread[parsed.message_id] = thread.id
    return thread, True


def sync_mailbox(db: Session, mailbox, limit: int = 50) -> tuple[int, int]:
    conn = connection_for(mailbox)
    fetched = fetch_recent(conn, limit=limit)
    if not fetched:
        mailbox.last_synced_at = datetime.now(timezone.utc).replace(tzinfo=None)
        db.commit()
        return 0, 0

    parsed_messages = [
        parse_raw(item.raw, item.uid, item.uidvalidity, seen=item.seen)
        for item in fetched
    ]
    parsed_messages.sort(key=lambda item: (item.sent_at, item.uid))

    existing_ids = {
        message.dedupe_key
        for message in db.scalars(
            select(Message).where(Message.mailbox_id == mailbox.id)
        )
    }
    message_id_to_thread = {
        message_id: thread_id
        for message_id, thread_id in db.execute(
            select(Message.message_id, Message.thread_id).where(
                Message.mailbox_id == mailbox.id,
                Message.message_id.is_not(None),
            )
        )
        if message_id
    }

    new_messages = 0
    seen_thread_ids: set[int] = set()

    for parsed in parsed_messages:
        dedupe_key = f"{parsed.uidvalidity}:{parsed.uid}"
        if dedupe_key in existing_ids:
            continue

        thread, created = _thread_for(
            db,
            mailbox.id,
            parsed,
            dedupe_key,
            message_id_to_thread,
        )
        message = Message(
            thread_id=thread.id,
            mailbox_id=mailbox.id,
            dedupe_key=dedupe_key,
            source="imap",
            remote_uid=parsed.uid,
            uidvalidity=parsed.uidvalidity,
            from_name=parsed.from_name,
            from_email=parsed.from_email,
            to_email=parsed.to_email,
            subject=parsed.subject,
            body_text=parsed.body_text,
            body_html=parsed.body_html,
            message_id=parsed.message_id,
            in_reply_to=parsed.in_reply_to,
            references=" ".join(parsed.references),
            sent_at=parsed.sent_at,
            is_me=False,
            has_attachments=parsed.has_attachments,
        )
        db.add(message)
        new_messages += 1
        if parsed.message_id:
            message_id_to_thread[parsed.message_id] = thread.id
        _append_uid(thread, parsed.uid, parsed.uidvalidity, parsed.message_id)
        seen_thread_ids.add(thread.id)
        thread.snippet = _snippet(parsed.body_text) or thread.snippet

        if parsed.has_attachments:
            thread.has_attachments = True
        if not parsed.seen:
            thread.is_read = False
        if parsed.sent_at > thread.last_message_at:
            thread.last_message_at = parsed.sent_at
        if not thread.snippet:
            thread.snippet = _snippet(parsed.body_text)

    if new_messages:
        mailbox.last_synced_at = datetime.now(timezone.utc).replace(tzinfo=None)
        db.commit()

    return len(seen_thread_ids), new_messages


def mark_thread_read(db: Session, thread: Thread) -> None:
    mailbox = db.get(Mailbox, thread.mailbox_id)
    if mailbox is None:
        raise RuntimeError("Mailbox not found")
    conn = connection_for(mailbox)
    uids = [
        entry["uid"]
        for entry in json.loads(thread.uids_json or "[]")
        if entry.get("uid")
    ]
    mark_seen(conn, uids)
    thread.is_read = True
    db.commit()


def reply_to_thread(db: Session, thread: Thread, body: str) -> Message:
    mailbox = db.get(Mailbox, thread.mailbox_id)
    if mailbox is None:
        raise RuntimeError("Mailbox not found")
    conn = connection_for(mailbox)
    last = db.scalar(
        select(Message)
        .where(Message.thread_id == thread.id)
        .order_by(Message.sent_at.desc(), Message.id.desc())
        .limit(1)
    )
    if last is None:
        raise RuntimeError("Thread has no messages")

    to = thread.from_email or last.from_email
    if not to:
        raise RuntimeError("No recipient for reply")

    subject = thread.subject or "Reply"
    if not subject.lower().startswith("re:"):
        subject = f"Re: {subject}"

    references = [
        ref.strip()
        for ref in (last.references or "").split()
        if ref.strip()
    ]
    if last.message_id:
        references.append(last.message_id)

    message_id = send_reply(
        conn,
        to=to,
        subject=subject,
        body=body,
        in_reply_to=last.message_id,
        references=references,
    )

    reply = Message(
        thread_id=thread.id,
        mailbox_id=mailbox.id,
        dedupe_key=f"smtp:{message_id}",
        source="smtp",
        remote_uid=None,
        uidvalidity=None,
        from_name="Millo",
        from_email=mailbox.smtp_username,
        to_email=to,
        subject=subject,
        body_text=body,
        body_html=None,
        message_id=message_id,
        in_reply_to=last.message_id,
        references=" ".join(references),
        sent_at=utcnow(),
        is_me=True,
        has_attachments=False,
    )
    db.add(reply)
    thread.last_message_at = reply.sent_at
    db.commit()
    return reply


def test_mailbox(db: Session, mailbox) -> None:
    conn = connection_for(mailbox)
    test_imap(conn)
    test_smtp(conn)