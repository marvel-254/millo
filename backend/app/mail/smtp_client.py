import smtplib
import ssl
import uuid
from datetime import datetime, timezone
from email.message import EmailMessage
from email.utils import format_datetime

from app.mail.imap_client import MailboxConnection


def _send(conn: MailboxConnection, message: EmailMessage) -> None:
    if conn.smtp_ssl:
        with smtplib.SMTP_SSL(
            conn.smtp_host, conn.smtp_port, timeout=30, context=ssl.create_default_context()
        ) as smtp:
            smtp.login(conn.smtp_username, conn.smtp_password)
            smtp.send_message(message)
    else:
        with smtplib.SMTP(conn.smtp_host, conn.smtp_port, timeout=30) as smtp:
            if conn.smtp_starttls:
                smtp.starttls(context=ssl.create_default_context())
            smtp.login(conn.smtp_username, conn.smtp_password)
            smtp.send_message(message)


def send_reply(
    conn: MailboxConnection,
    *,
    to: str,
    subject: str,
    body: str,
    in_reply_to: str | None,
    references: list[str],
) -> str:
    message = EmailMessage()
    message["From"] = conn.smtp_username
    message["To"] = to
    message["Subject"] = subject
    message["Date"] = format_datetime(datetime.now(timezone.utc))
    message_id = f"<{uuid.uuid4().hex}@millo.local>"
    message["Message-ID"] = message_id
    if in_reply_to:
        message["In-Reply-To"] = in_reply_to
    if references:
        message["References"] = " ".join(references)
    message.set_content(body)
    _send(conn, message)
    return message_id


def test_smtp(conn: MailboxConnection) -> None:
    if conn.smtp_ssl:
        with smtplib.SMTP_SSL(
            conn.smtp_host, conn.smtp_port, timeout=20, context=ssl.create_default_context()
        ) as smtp:
            smtp.login(conn.smtp_username, conn.smtp_password)
            smtp.noop()
    else:
        with smtplib.SMTP(conn.smtp_host, conn.smtp_port, timeout=20) as smtp:
            if conn.smtp_starttls:
                smtp.starttls(context=ssl.create_default_context())
            smtp.login(conn.smtp_username, conn.smtp_password)
            smtp.noop()