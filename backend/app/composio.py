import os
from typing import Any

import httpx

COMPOSIO_API_KEY = os.getenv("COMPOSIO_API_KEY", "")
COMPOSIO_BASE_URL = os.getenv(
    "COMPOSIO_BASE_URL", "https://backend.composio.dev/api/v3.1"
)
COMPOSIO_USER_ID = os.getenv("COMPOSIO_USER_ID", "")
COMPOSIO_GMAIL_ACCOUNT_ID = os.getenv("COMPOSIO_GMAIL_ACCOUNT_ID", "")
COMPOSIO_GOOGLEDRIVE_ACCOUNT_ID = os.getenv(
    "COMPOSIO_GOOGLEDRIVE_ACCOUNT_ID", ""
)

TOOL_CATALOG: dict[str, dict[str, Any]] = {
    "GMAIL_SEND_EMAIL": {
        "toolkit": "gmail",
        "description": "Send an email from the connected Gmail account.",
        "required": ["recipient_email", "subject", "body"],
        "account_env": "COMPOSIO_GMAIL_ACCOUNT_ID",
    },
    "GMAIL_CREATE_EMAIL_DRAFT": {
        "toolkit": "gmail",
        "description": "Create a draft email in the connected Gmail account.",
        "required": ["recipient_email", "subject", "body"],
        "account_env": "COMPOSIO_GMAIL_ACCOUNT_ID",
    },
    "GITHUB_CREATE_ISSUE": {
        "toolkit": "github",
        "description": "Create an issue in a GitHub repository.",
        "required": ["owner", "repo", "title", "body"],
        "account_env": "COMPOSIO_GITHUB_ACCOUNT_ID",
    },
    "GOOGLEDRIVE_CREATE_FILE": {
        "toolkit": "googledrive",
        "description": "Create a text file in Google Drive.",
        "required": ["name", "content"],
        "account_env": "COMPOSIO_GOOGLEDRIVE_ACCOUNT_ID",
    },
}


class ComposioError(Exception):
    pass


def _headers() -> dict[str, str]:
    return {
        "Content-Type": "application/json",
        "Accept": "application/json",
        "x-api-key": COMPOSIO_API_KEY,
    }


def _post(url: str, payload: dict[str, Any], timeout: float = 60.0) -> dict[str, Any]:
    if not COMPOSIO_API_KEY:
        raise ComposioError(
            "Composio is not configured on the server. Set COMPOSIO_API_KEY "
            "in the Millo Render service."
        )
    try:
        response = httpx.post(
            url, headers=_headers(), json=payload, timeout=timeout
        )
    except httpx.HTTPError as exc:
        raise ComposioError(f"Composio request failed: {exc}") from exc
    if response.status_code >= 400:
        raise ComposioError(
            f"Composio returned HTTP {response.status_code}: "
            f"{response.text[:400]}"
        )
    try:
        data = response.json()
    except ValueError as exc:
        raise ComposioError("Composio returned invalid JSON.") from exc
    if not isinstance(data, dict):
        raise ComposioError("Composio returned an unexpected response.")
    return data


def list_connected_accounts() -> list[dict[str, Any]]:
    url = f"{COMPOSIO_BASE_URL.rstrip('/')}/connected_accounts"
    try:
        response = httpx.get(
            url,
            headers=_headers(),
            params={"limit": 100, "statuses": "ACTIVE"},
            timeout=30.0,
        )
    except httpx.HTTPError as exc:
        raise ComposioError(f"Composio request failed: {exc}") from exc
    if response.status_code >= 400:
        raise ComposioError(
            f"Composio returned HTTP {response.status_code}: "
            f"{response.text[:400]}"
        )
    try:
        data = response.json()
    except ValueError as exc:
        raise ComposioError("Composio returned invalid JSON.") from exc
    items = data.get("items") if isinstance(data, dict) else None
    if not isinstance(items, list):
        return []
    accounts: list[dict[str, Any]] = []
    for item in items:
        if not isinstance(item, dict):
            continue
        toolkit = item.get("toolkit")
        slug = toolkit.get("slug") if isinstance(toolkit, dict) else None
        accounts.append(
            {
                "id": item.get("id"),
                "toolkit": slug,
                "status": item.get("status"),
                "alias": item.get("alias"),
                "user_id": item.get("user_id"),
            }
        )
    if COMPOSIO_USER_ID:
        accounts = [
            account for account in accounts if account.get("user_id") == COMPOSIO_USER_ID
        ]
    return accounts


def account_for_tool(tool_slug: str) -> str | None:
    tool = TOOL_CATALOG.get(tool_slug)
    if tool is None:
        return None
    account_id = os.getenv(tool["account_env"], "")
    if account_id:
        return account_id
    try:
        accounts = list_connected_accounts()
    except ComposioError:
        return None
    toolkit = tool["toolkit"]
    matches = [item for item in accounts if item.get("toolkit") == toolkit]
    return matches[0]["id"] if matches else None


def execute_tool(
    tool_slug: str,
    arguments: dict[str, Any],
    connected_account_id: str | None = None,
) -> dict[str, Any]:
    if tool_slug not in TOOL_CATALOG:
        raise ComposioError(f"Unknown tool: {tool_slug}")
    missing = [name for name in TOOL_CATALOG[tool_slug]["required"] if name not in arguments]
    if missing:
        raise ComposioError(f"Missing arguments: {', '.join(missing)}")
    account_id = connected_account_id or account_for_tool(tool_slug)
    if not account_id:
        raise ComposioError(
            f"No connected {TOOL_CATALOG[tool_slug]['toolkit']} account is "
            "available. Connect it in Composio first."
        )
    body: dict[str, Any] = {
        "connected_account_id": account_id,
        "arguments": arguments,
    }
    if COMPOSIO_USER_ID:
        body["user_id"] = COMPOSIO_USER_ID
    url = f"{COMPOSIO_BASE_URL.rstrip('/')}/tools/execute/{tool_slug}"
    data = _post(url, body)
    if data.get("successful") is False or "error" in data:
        raise ComposioError(str(data.get("error") or "Composio execution failed"))
    return data.get("data", data)