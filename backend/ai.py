"""Claude-powered recipe generation (free-text prompt → recipe).

Extraction from URLs lives in extraction.py.
"""
import json
import os

from anthropic import Anthropic

_client: Anthropic | None = None
MODEL = "claude-sonnet-4-6"


def client() -> Anthropic:
    global _client
    if _client is None:
        key = os.environ.get("ANTHROPIC_API_KEY")
        if not key:
            raise RuntimeError("ANTHROPIC_API_KEY is not set")
        _client = Anthropic(api_key=key)
    return _client


SCHEMA_PROMPT = """Return ONLY valid JSON, matching:
{
  "name": string,
  "description": string (one sentence),
  "servings": int,
  "instructions": string (numbered steps),
  "ingredients": [{"name": string, "quantity": number, "unit": string}],
  "claimed_time_min": int,
  "claimed_difficulty": "easy" | "medium" | "hard",
  "cuisine": string,
  "tags": string[]
}
Ingredient names must be grocery-store names (e.g. 'yellow onion', not 'one large yellow onion, diced')."""


def generate_recipe(prompt: str, servings: int = 4) -> dict:
    resp = client().messages.create(
        model=MODEL,
        max_tokens=2048,
        system="You are a recipe developer who outputs structured JSON for grocery shopping.",
        messages=[{
            "role": "user",
            "content": f"Create a recipe for: {prompt}\nServings: {servings}\n\n{SCHEMA_PROMPT}",
        }],
    )
    text = resp.content[0].text.strip()
    if text.startswith("```"):
        text = text.strip("`").split("\n", 1)[1].rsplit("\n", 1)[0]
    return json.loads(text)
