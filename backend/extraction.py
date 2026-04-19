"""Video-to-recipe extraction pipeline.

Production would:
  1. Download video with yt-dlp.
  2. Transcribe audio with Whisper (Groq for speed).
  3. OCR frames for on-screen text.
  4. Feed all signals + caption + top comments into Claude.

This module ships a lean version: fetch page metadata + caption where possible,
then ask Claude to structure a recipe. Swap `_fetch_context` for the full
audio/visual pipeline when ready.
"""
import json
import os
import re
from urllib.parse import urlparse

from anthropic import Anthropic

MODEL = "claude-sonnet-4-6"

_client: Anthropic | None = None


def client() -> Anthropic:
    global _client
    if _client is None:
        key = os.environ.get("ANTHROPIC_API_KEY")
        if not key:
            raise RuntimeError("ANTHROPIC_API_KEY is not set")
        _client = Anthropic(api_key=key)
    return _client


def detect_platform(url: str) -> str:
    host = urlparse(url).netloc.lower()
    if "tiktok" in host:
        return "tiktok"
    if "instagram" in host:
        return "instagram"
    if "youtube" in host or "youtu.be" in host:
        return "youtube"
    return "web"


SCHEMA_PROMPT = """Return ONLY valid JSON, no prose, matching:
{
  "name": string,
  "description": string (one sentence),
  "servings": int,
  "instructions": string (numbered steps, newline-separated),
  "ingredients": [{"name": string, "quantity": number, "unit": string}],
  "creator_handle": string | null,
  "claimed_time_min": int | null,
  "claimed_difficulty": "easy" | "medium" | "hard" | null,
  "cuisine": string | null,
  "tags": string[]
}
Ingredient names must be short grocery-store names (e.g. "yellow onion", not "1 large yellow onion, diced").
"""


def extract_from_url(url: str) -> dict:
    platform = detect_platform(url)
    context = _fetch_context(url, platform)

    resp = client().messages.create(
        model=MODEL,
        max_tokens=2048,
        system=(
            "You extract structured recipes from social media posts. "
            "If the post does not contain a recipe, respond with a JSON object "
            "containing a single key: {\"error\": \"not a recipe\"}."
        ),
        messages=[
            {
                "role": "user",
                "content": (
                    f"Source URL: {url}\nPlatform: {platform}\n\n"
                    f"Available context:\n{context}\n\n{SCHEMA_PROMPT}"
                ),
            }
        ],
    )
    text = resp.content[0].text.strip()
    if text.startswith("```"):
        text = text.strip("`").split("\n", 1)[1].rsplit("\n", 1)[0]
    data = json.loads(text)
    if "error" in data:
        raise ValueError(data["error"])
    data["video_url"] = url
    data["video_platform"] = platform
    return data


# ---------- stub fetcher ----------

_HANDLE_RE = re.compile(r"@([a-zA-Z0-9_.]{2,30})")


def _fetch_context(url: str, platform: str) -> str:
    """Stubbed: in production, call yt-dlp + Whisper + OCR.

    For now we just pull a handle from the URL when present so Claude has
    something to work with while developing. Replace with real pipeline.
    """
    handle_match = _HANDLE_RE.search(url)
    pieces = [f"(no transcript available in dev mode)"]
    if handle_match:
        pieces.append(f"Creator handle: @{handle_match.group(1)}")
    return "\n".join(pieces)
