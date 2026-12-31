import os
import json
from typing import Any

import httpx

AI_API_KEY = os.getenv("AI_API_KEY", "")
AI_BASE_URL = os.getenv("AI_BASE_URL", "https://api.openai.com/v1/chat/completions")
AI_MODEL = os.getenv("AI_MODEL", "gpt-4o-mini")
AI_EMBEDDING_MODEL = os.getenv(
    "AI_EMBEDDING_MODEL", "text-embedding-3-small"
)
AI_EMBEDDING_BASE_URL = os.getenv(
    "AI_EMBEDDING_BASE_URL", "https://api.openai.com/v1"
)


class AiUnavailable(Exception):
    pass


class AiError(Exception):
    pass


def _headers() -> dict[str, str]:
    return {
        "Content-Type": "application/json",
        "Accept": "application/json",
        "Authorization": f"Bearer {AI_API_KEY}",
    }


def _post_json(url: str, payload: dict[str, Any], timeout: float = 60.0) -> dict[str, Any]:
    try:
        response = httpx.post(url, headers=_headers(), json=payload, timeout=timeout)
    except httpx.HTTPError as exc:
        raise AiError(f"AI request failed: {exc}") from exc
    if response.status_code != 200:
        raise AiError(
            f"AI provider returned HTTP {response.status_code}: "
            f"{response.text[:300]}"
        )
    try:
        data = response.json()
    except ValueError as exc:
        raise AiError("AI provider returned invalid JSON.") from exc
    if not isinstance(data, dict):
        raise AiError("AI provider returned an unexpected response.")
    return data


def complete(
    messages: list[dict[str, str]],
    model: str | None = None,
    max_tokens: int = 900,
) -> str:
    if not AI_API_KEY:
        raise AiUnavailable(
            "AI is not configured on the server. Set AI_API_KEY in the "
            "Millo Render service."
        )
    payload = {
        "model": model or AI_MODEL,
        "messages": messages,
        "max_tokens": max_tokens,
        "temperature": 0.2,
    }
    data = _post_json(AI_BASE_URL, payload)
    choices = data.get("choices")
    if not isinstance(choices, list) or not choices:
        raise AiError("AI provider returned no choices.")
    first = choices[0]
    if not isinstance(first, dict):
        raise AiError("AI provider returned an unexpected choice.")
    message = first.get("message")
    content = message.get("content") if isinstance(message, dict) else None
    if not isinstance(content, str) or not content.strip():
        raise AiError("AI provider returned an empty response.")
    return content.strip()


def complete_json(
    messages: list[dict[str, str]],
    model: str | None = None,
    max_tokens: int = 1200,
) -> dict[str, Any]:
    raw = complete(messages, model=model, max_tokens=max_tokens)
    text = raw.strip()
    if text.startswith("```"):
        text = text.replace("```json", "").replace("```", "", 1)
        text = text.strip()
    start = text.find("{")
    end = text.rfind("}")
    if start < 0 or end <= start:
        raise AiError("AI response was not a JSON object.")
    try:
        decoded = json.loads(text[start : end + 1])
    except Exception as exc:
        raise AiError("AI response was not valid JSON.") from exc
    if not isinstance(decoded, dict):
        raise AiError("AI response was not a JSON object.")
    return decoded


def embed(input: str, model: str | None = None) -> list[float]:
    if not AI_API_KEY:
        raise AiUnavailable(
            "AI is not configured on the server. Set AI_API_KEY in the "
            "Millo Render service."
        )
    url = AI_EMBEDDING_BASE_URL.rstrip("/") + "/embeddings"
    data = _post_json(
        url,
        {"model": model or AI_EMBEDDING_MODEL, "input": input},
        timeout=60.0,
    )
    items = data.get("data")
    if not isinstance(items, list) or not items:
        raise AiError("AI embedding response had no data.")
    first = items[0]
    if not isinstance(first, dict):
        raise AiError("AI embedding response had an unexpected item.")
    vector = first.get("embedding")
    if not isinstance(vector, list):
        raise AiError("AI embedding response had no vector.")
    return [float(value) for value in vector if isinstance(value, (int, float))]