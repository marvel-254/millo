import re
from dataclasses import dataclass
from datetime import datetime, timezone
from email import message_from_bytes
from email.header import decode_header, make_header
from email.utils import getaddresses, parsedate_to_datetime


@dataclass
class FetchedMessage:
    uid: str
    uidvalidity: int
    raw: bytes
    seen: bool = False


@dataclass
class ParsedMessage:
    uid: str
    uidvalidity: int
    message_id: str | None
    in_reply_to: str | None
    references: list[str]
    from_name: str | None
    from_email: str | None
    to_email: str | None
    subject: str
    body_text: str
    body_html: str | None
    sent_at: datetime
    has_attachments: bool
    seen: bool = False


def _header(value: str | None) -> str | None:
    if not value:
        return None
    try:
        return str(make_header(decode_header(value)))
    except Exception:
        return value


def _addresses(value: str | None) -> tuple[str | None, str | None]:
    if not value:
        return None, None
    addresses = getaddresses([value])
    if not addresses:
        return None, None
    name, email = addresses[0]
    return (name or None), (email or None)


def _first_address(value: str | None) -> str | None:
    if not value:
        return None
    addresses = getaddresses([value])
    return addresses[0][1] if addresses else None


def _extract_bodies(msg):
    plain = None
    html = None
    for part in msg.walk():
        if part.is_multipart() or part.get_filename():
            continue
        content_type = part.get_content_type()
        if content_type == "text/plain" and plain is None:
            plain = _decode_body(part)
        elif content_type == "text/html" and html is None:
            html = _decode_body(part)
    return plain, html


def _decode_body(part) -> str:
    if part is None:
        return ""
    try:
        content = part.get_content()
    except Exception:
        payload = part.get_payload(decode=True) or b""
        content = payload.decode(part.get_content_charset() or "utf-8", errors="replace")
    if isinstance(content, str):
        return content
    return str(content)


def _strip_html(html: str) -> str:
    text = re.sub(r"<script\b[^>]*>.*?</script>", " ", html, flags=re.I | re.S)
    text = re.sub(r"<style\b[^>]*>.*?</style>", " ", text, flags=re.I | re.S)
    text = re.sub(r"<br\s*/?>", "\n", text, flags=re.I)
    text = re.sub(r"</p>", "\n", text, flags=re.I)
    text = re.sub(r"<[^>]+>", " ", text)
    return re.sub(r"[ \t]+", " ", text).strip()


def parse_raw(
    raw: bytes,
    uid: str,
    uidvalidity: int,
    seen: bool = False,
) -> ParsedMessage:
    msg = message_from_bytes(raw)
    from_name, from_email = _addresses(_header(msg.get("From")))
    to_email = _first_address(_header(msg.get("To")))

    subject = _header(msg.get("Subject")) or "(no subject)"
    message_id = _header(msg.get("Message-ID"))
    in_reply_to = _header(msg.get("In-Reply-To"))
    references_header = _header(msg.get("References"))
    references = [ref.strip() for ref in re.split(r"\s+", references_header or "") if ref.strip()]

    body_text, body_html = _extract_bodies(msg)
    if not body_text and body_html:
        body_text = _strip_html(body_html)
    if not body_html:
        body_html = None

    has_attachments = False
    for part in msg.walk():
        if part is msg:
            continue
        if part.get_filename() or part.get("Content-Disposition", "").lower().find("attachment") != -1:
            has_attachments = True
            break

    date_value = msg.get("Date")
    try:
        sent_at = parsedate_to_datetime(date_value) if date_value else datetime.now(timezone.utc)
    except (TypeError, ValueError):
        sent_at = datetime.now(timezone.utc)
    if sent_at.tzinfo is None:
        sent_at = sent_at.replace(tzinfo=timezone.utc)

    return ParsedMessage(
        uid=uid,
        uidvalidity=uidvalidity,
        message_id=message_id,
        in_reply_to=in_reply_to,
        references=references,
        from_name=from_name,
        from_email=from_email,
        to_email=to_email,
        subject=subject,
        body_text=body_text.strip(),
        body_html=body_html,
        sent_at=sent_at.replace(tzinfo=None),
        has_attachments=has_attachments,
        seen=seen,
    )