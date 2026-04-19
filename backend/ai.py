"""Claude-powered recipe generation and ingredient parsing."""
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


RECIPE_SCHEMA_PROMPT = """Return ONLY valid JSON matching this schema:
{
  "name": "string - recipe name",
  "description": "string - one-sentence description",
  "servings": integer,
  "instructions": "string - numbered steps separated by newlines",
  "ingredients": [
    {"name": "grocery-style ingredient name (no adjectives like 'chopped')",
     "quantity": number,
     "unit": "standard unit (cup, tbsp, tsp, oz, lb, each, clove, bunch, stalk)"}
  ]
}
No prose, no markdown fences — just the JSON object."""


def generate_recipe(prompt: str, servings: int = 4) -> dict:
    """Ask Claude to produce a structured recipe from a free-text prompt."""
    resp = client().messages.create(
        model=MODEL,
        max_tokens=2048,
        system=(
            "You are a recipe developer who outputs structured JSON suitable for "
            "grocery shopping. Ingredient names must be simple product-store names "
            "(e.g. 'yellow onion', not 'one large yellow onion, finely diced')."
        ),
        messages=[
            {
                "role": "user",
                "content": f"Create a recipe for: {prompt}\nServings: {servings}\n\n{RECIPE_SCHEMA_PROMPT}",
            }
        ],
    )
    text = resp.content[0].text.strip()
    if text.startswith("```"):
        text = text.strip("`").split("\n", 1)[1].rsplit("\n", 1)[0]
    return json.loads(text)


def refine_search_term(ingredient_name: str) -> str:
    """Collapse a recipe ingredient into a short Safeway search term."""
    resp = client().messages.create(
        model=MODEL,
        max_tokens=64,
        system=(
            "You map recipe ingredient names to short grocery store search queries. "
            "Respond with only the search phrase (2-4 words, no punctuation)."
        ),
        messages=[{"role": "user", "content": ingredient_name}],
    )
    return resp.content[0].text.strip().strip('"').strip("'")
