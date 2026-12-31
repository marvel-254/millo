import imaplib
import re
import ssl
from dataclasses import dataclass

from app.mail.parse import FetchedMessage


@dataclass
class MailboxConnection:
    imap_host: str
    imap_port: int
    imap_username: str
    imap_password: str
    imap_ssl: bool
    folder: str
    smtp_host: str
    smtp_port: int
    smtp_username: str
    smtp_password: str
    smtp_ssl: bool
    smtp_starttls: bool


def connect_imap(conn: MailboxConnection) -> imaplib.IMAP4:
    if conn.imap_ssl:
        client = imaplib.IMAP4_SSL(
            conn.imap_host, conn.imap_port, ssl_context=ssl.create_default_context()
        )
    else:
        client = imaplib.IMAP4(conn.imap_host, conn.imap_port)
        client.starttls(context=ssl.create_default_context())
    client.login(conn.imap_username, conn.imap_password)
    client.select(conn.folder, readonly=False)
    return client


def _uidvalidity(client: imaplib.IMAP4, folder: str) -> int:
    status, data = client.uid("status", folder, "(UIDVALIDITY)")
    if status != "OK" or not data or not data[0]:
        return 1
    match = re.search(rb"UIDVALIDITY\s+(\d+)", data[0])
    return int(match.group(1)) if match else 1


def fetch_recent(conn: MailboxConnection, limit: int = 50) -> list[FetchedMessage]:
    client = connect_imap(conn)
    try:
        status, data = client.uid("search", None, "ALL")
        if status != "OK" or not data or data[0] in (b"", None):
            return []
        uids = [item.decode() for item in data[0].split() if item]
        uids = sorted(uids, key=int, reverse=True)[:limit]
        if not uids:
            return []

        uidvalidity = _uidvalidity(client, conn.folder)
        status, fetched = client.uid(
            "fetch", ",".join(uids), "(UID FLAGS RFC822)"
        )
        if status != "OK":
            raise RuntimeError("IMAP fetch failed")

        result: list[FetchedMessage] = []
        pending_uid: str | None = None
        for item in fetched:
            if isinstance(item, tuple) and len(item) >= 2:
                prefix = item[0]
                text = prefix.decode(errors="replace") if isinstance(prefix, bytes) else str(prefix)
                match = re.search(r"UID\s+(\d+)", text)
                if match:
                    pending_uid = match.group(1)
                seen = "\\Seen" in text
                payload = item[1]
                if isinstance(payload, (bytes, bytearray)) and pending_uid is not None:
                    result.append(
                        FetchedMessage(pending_uid, uidvalidity, bytes(payload), seen)
                    )
                    pending_uid = None

        known = {item.uid for item in result}
        missing = [uid for uid in uids if uid not in known]
        for uid in missing:
            status, one = client.uid("fetch", uid.encode(), "(RFC822)")
            if status != "OK":
                continue
            for item in one:
                if isinstance(item, tuple) and len(item) > 1 and isinstance(item[1], (bytes, bytearray)):
                    result.append(FetchedMessage(uid, uidvalidity, bytes(item[1])))
        return result
    finally:
        try:
            client.logout()
        except Exception:
            pass


def mark_seen(conn: MailboxConnection, uids: list[str]) -> None:
    if not uids:
        return
    client = connect_imap(conn)
    try:
        client.uid("store", ",".join(uids), "+FLAGS", "(\\Seen)")
    finally:
        try:
            client.logout()
        except Exception:
            pass


def test_imap(conn: MailboxConnection) -> None:
    client = connect_imap(conn)
    try:
        client.noop()
    finally:
        try:
            client.logout()
        except Exception:
            pass