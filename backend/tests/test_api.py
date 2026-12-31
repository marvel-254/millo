import os
import sys
import uuid
from datetime import datetime, timezone
from email.message import EmailMessage
from pathlib import Path

import pytest
from cryptography.fernet import Fernet
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

os.environ.setdefault("APP_ENV", "development")
os.environ["JWT_SECRET"] = "test-secret-with-more-than-thirty-characters"
os.environ["MAIL_ENCRYPTION_KEY"] = Fernet.generate_key().decode()

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from app.main import app  # noqa: E402
import app.main as app_module  # noqa: E402
from app.db import Base, get_db  # noqa: E402
from app.mail.parse import FetchedMessage  # noqa: E402
import app.services.mail_sync as mail_sync  # noqa: E402


engine = create_engine(
    "sqlite://",
    connect_args={"check_same_thread": False},
    poolclass=StaticPool,
)
Base.metadata.create_all(bind=engine)
TestingSession = sessionmaker(bind=engine, autoflush=False, expire_on_commit=False)


def override_get_db():
    db = TestingSession()
    try:
        yield db
    finally:
        db.close()


app.dependency_overrides[get_db] = override_get_db
client = TestClient(app)


def make_raw(
    *,
    message_id: str,
    from_email: str,
    from_name: str,
    to_email: str = "me@example.com",
    subject: str = "Hello",
    body: str = "Body text",
    in_reply_to: str | None = None,
    references: list[str] | None = None,
    html: str | None = None,
    attachment: bool = False,
) -> bytes:
    message = EmailMessage()
    message["From"] = f"{from_name} <{from_email}>"
    message["To"] = to_email
    message["Subject"] = subject
    message["Date"] = datetime.now(timezone.utc).strftime("%a, %d %b %Y %H:%M:%S +0000")
    message["Message-ID"] = message_id
    if in_reply_to:
        message["In-Reply-To"] = in_reply_to
    if references:
        message["References"] = " ".join(references)
    if html:
        message.set_content(body)
        message.add_alternative(html, subtype="html")
    else:
        message.set_content(body)
    if attachment:
        message.add_attachment("dummy", filename="notes.txt")
    return message.as_bytes()


def auth_headers() -> dict[str, str]:
    email = f"user-{uuid.uuid4().hex}@example.com"
    response = client.post(
        "/api/auth/signup",
        json={"email": email, "password": "password123"},
    )
    assert response.status_code == 200, response.text
    token = response.json()["token"]
    return {"Authorization": f"Bearer {token}"}


def connect_mailbox(headers: dict[str, str]) -> dict:
    payload = {
        "imap_host": "imap.example.com",
        "imap_port": 993,
        "imap_username": "me@example.com",
        "imap_password": "imap-password",
        "imap_ssl": True,
        "folder": "INBOX",
        "smtp_host": "smtp.example.com",
        "smtp_port": 587,
        "smtp_username": "me@example.com",
        "smtp_password": "smtp-password",
        "smtp_ssl": False,
        "smtp_starttls": True,
    }
    response = client.post("/api/mailboxes", json=payload, headers=headers)
    assert response.status_code == 201, response.text
    return response.json()


def test_auth_flow():
    email = f"auth-{uuid.uuid4().hex}@example.com"
    response = client.post(
        "/api/auth/signup",
        json={"email": email, "password": "password123"},
    )
    assert response.status_code == 200
    token = response.json()["token"]
    headers = {"Authorization": f"Bearer {token}"}
    assert client.get("/api/auth/me", headers=headers).json()["email"] == email

    bad = client.post(
        "/api/auth/login",
        json={"email": email, "password": "wrong-password"},
    )
    assert bad.status_code == 401

    duplicate = client.post(
        "/api/auth/signup",
        json={"email": email, "password": "password123"},
    )
    assert duplicate.status_code == 409


def test_mailbox_sync_thread_and_reply(monkeypatch):
    headers = auth_headers()
    monkeypatch.setattr(
        mail_sync,
        "test_mailbox",
        lambda db, mailbox: None,
    )
    monkeypatch.setattr(app_module, "test_mailbox", lambda db, mailbox: None)
    mailbox = connect_mailbox(headers)
    assert "imap_password" not in mailbox
    assert "smtp_password" not in mailbox

    sam_raw = make_raw(
        message_id="<sam-1@example.com>",
        from_email="sam@example.com",
        from_name="Sam Rivera",
        subject="Lease renewal",
        body="The lease needs a signature.",
    )
    reply_raw = make_raw(
        message_id="<me-1@example.com>",
        from_email="me@example.com",
        from_name="Millo User",
        subject="Re: Lease renewal",
        body="I will sign it tonight.",
        in_reply_to="<sam-1@example.com>",
        references=["<sam-1@example.com>"],
    )
    sam_reply_raw = make_raw(
        message_id="<sam-2@example.com>",
        from_email="sam@example.com",
        from_name="Sam Rivera",
        subject="Re: Lease renewal",
        body="Sounds good.",
        in_reply_to="<me-1@example.com>",
        references=["<sam-1@example.com>", "<me-1@example.com>"],
    )
    monkeypatch.setattr(
        mail_sync,
        "fetch_recent",
        lambda conn, limit=50: [
            FetchedMessage("1", 1, sam_raw, seen=False),
            FetchedMessage("2", 1, reply_raw, seen=True),
            FetchedMessage("3", 1, sam_reply_raw, seen=False),
        ],
    )

    sync_response = client.post(f"/api/mailboxes/{mailbox['id']}/sync", headers=headers)
    assert sync_response.status_code == 200, sync_response.text
    assert sync_response.json()["new_messages"] == 3

    threads = client.get("/api/threads", headers=headers).json()
    assert len(threads) == 1
    assert threads[0]["subject"] == "Lease renewal"
    assert threads[0]["unread"] is True

    thread_id = threads[0]["id"]
    detail = client.get(f"/api/threads/{thread_id}", headers=headers).json()
    assert len(detail["messages"]) == 3
    assert detail["messages"][0]["body"] == "The lease needs a signature."
    assert detail["messages"][1]["from_me"] is False
    assert detail["messages"][1]["body"] == "I will sign it tonight."
    assert detail["messages"][2]["body"] == "Sounds good."

    sent = {}

    def fake_send_reply(conn, **kwargs):
        sent.update(kwargs)
        return "<reply-2@example.com>"

    monkeypatch.setattr(mail_sync, "send_reply", fake_send_reply)
    reply_response = client.post(
        f"/api/threads/{thread_id}/reply",
        json={"body": "I will sign it tonight."},
        headers=headers,
    )
    assert reply_response.status_code == 200, reply_response.text
    assert sent["to"] == "sam@example.com"
    assert sent["subject"] == "Re: Lease renewal"
    assert sent["in_reply_to"] == "<sam-2@example.com>"
    assert reply_response.json()["from_me"] is True

    duplicate_sync = client.post(f"/api/mailboxes/{mailbox['id']}/sync", headers=headers)
    assert duplicate_sync.status_code == 200
    assert duplicate_sync.json()["new_messages"] == 0


def test_invalid_mailbox_is_rejected(monkeypatch):
    headers = auth_headers()

    def failing_test_mailbox(db, mailbox):
        raise RuntimeError("IMAP login failed")

    monkeypatch.setattr(mail_sync, "test_mailbox", failing_test_mailbox)
    monkeypatch.setattr(app_module, "test_mailbox", failing_test_mailbox)
    response = client.post(
        "/api/mailboxes",
        json={
            "imap_host": "imap.example.com",
            "imap_port": 993,
            "imap_username": "me@example.com",
            "imap_password": "wrong",
            "smtp_host": "smtp.example.com",
            "smtp_port": 587,
            "smtp_username": "me@example.com",
            "smtp_password": "wrong",
        },
        headers=headers,
    )
    assert response.status_code == 400
    assert "Mailbox connection failed" in response.json()["detail"]


def test_mailbox_passwords_are_encrypted_at_rest(monkeypatch):
    monkeypatch.setattr(app_module, "test_mailbox", lambda db, mailbox: None)
    monkeypatch.setattr(mail_sync, "test_mailbox", lambda db, mailbox: None)
    headers = auth_headers()
    mailbox = connect_mailbox(headers)
    from app.models import Mailbox
    from app.security import decrypt_secret

    db = TestingSession()
    try:
        row = db.get(Mailbox, int(mailbox["id"]))
        assert "imap-password" not in row.imap_password_enc
        assert "smtp-password" not in row.smtp_password_enc
        assert decrypt_secret(row.imap_password_enc) == "imap-password"
        assert decrypt_secret(row.smtp_password_enc) == "smtp-password"
    finally:
        db.close()


def test_parse_handles_html_and_attachments():
    from app.mail.parse import parse_raw

    raw = make_raw(
        message_id="<html-1@example.com>",
        from_email="sam@example.com",
        from_name="Sam",
        subject="HTML",
        body="Plain fallback",
        html="<p>Hello <b>world</b></p>",
        attachment=True,
    )
    parsed = parse_raw(raw, "1", 1)
    assert "Plain fallback" in parsed.body_text
    assert "<b>world</b>" in (parsed.body_html or "")
    assert parsed.has_attachments is True


def test_smtp_reply_builds_headers(monkeypatch):
    import smtplib

    from app.mail.imap_client import MailboxConnection
    from app.mail.smtp_client import send_reply

    sent = []

    class FakeSMTP:
        def __init__(self, host, port, timeout=None):
            self.host = host
            self.port = port

        def __enter__(self):
            return self

        def __exit__(self, *args):
            return False

        def starttls(self, context=None):
            return None

        def login(self, username, password):
            return None

        def send_message(self, message):
            sent.append(message)

    monkeypatch.setattr(smtplib, "SMTP", FakeSMTP)
    conn = MailboxConnection(
        imap_host="imap.example.com",
        imap_port=993,
        imap_username="me@example.com",
        imap_password="imap",
        imap_ssl=True,
        folder="INBOX",
        smtp_host="smtp.example.com",
        smtp_port=587,
        smtp_username="me@example.com",
        smtp_password="smtp",
        smtp_ssl=False,
        smtp_starttls=False,
    )
    message_id = send_reply(
        conn,
        to="sam@example.com",
        subject="Re: Hello",
        body="Reply body",
        in_reply_to="<original@example.com>",
        references=["<original@example.com>"],
    )
    assert len(sent) == 1
    message = sent[0]
    assert message["To"] == "sam@example.com"
    assert message["Subject"] == "Re: Hello"
    assert message["In-Reply-To"] == "<original@example.com>"
    assert message["References"] == "<original@example.com>"
    assert message["Message-ID"] == message_id
    assert "Reply body" in message.get_content()