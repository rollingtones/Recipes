# Recipes → Safeway Cart

A small web app that turns recipes into a Safeway grocery cart.

You pick (or AI-generate) a recipe, the app searches Safeway's catalog for
each ingredient, you confirm the right products, and it pushes them into
your Safeway cart for pickup or delivery checkout.

## Stack

- **Backend**: Python 3.11 + FastAPI + SQLite
- **AI**: Anthropic Claude (`claude-sonnet-4-6`) for recipe generation and
  ingredient-to-search-term refinement
- **Frontend**: Static HTML/CSS/JS served by FastAPI
- **Safeway**: Unofficial internal `abs/pub/xapi` REST endpoints

## How it works

1. `backend/db.py` — SQLite store with seed recipes (curry, bolognese, etc.).
2. `backend/ai.py` — Claude calls to generate structured recipes and to
   convert ingredient names into grocery search phrases.
3. `backend/safeway.py` — thin wrapper around Safeway's product search and
   `cart-items` endpoints, authenticated with credentials captured from a
   logged-in browser session.
4. `backend/main.py` — FastAPI app exposing `/api/recipes`,
   `/api/recipes/generate`, `/api/match`, and `/api/cart/add`.
5. `frontend/` — UI: browse recipes, generate new ones, preview Safeway
   product candidates per ingredient, and push selected items to cart.

## Setup

```bash
python -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env
# fill in ANTHROPIC_API_KEY and Safeway credentials (see below)
uvicorn backend.main:app --reload --port 8000
```

Open <http://localhost:8000>.

## Getting Safeway credentials

Safeway has **no public API**. To talk to the same endpoints their web app
uses, capture these from a logged-in browser session:

1. Log in at <https://www.safeway.com>.
2. Open DevTools → Network.
3. Load any page that fetches cart data (e.g. click the cart icon).
4. Find a request to `www.safeway.com/abs/pub/xapi/...` and copy:
   - Request header `OCP-APIM-Subscription-Key` → `SAFEWAY_OCP_APIM_KEY`
   - Cookie `SWY_SSO_TOKEN` (or the bearer token in `Authorization`) →
     `SAFEWAY_SWY_SSO_TOKEN`
   - Your store ID (visible in the URL or request params) → `SAFEWAY_STORE_ID`

Paste those into `.env`.

These tokens expire and will need to be refreshed periodically — this is
the cost of using an unofficial API. If calls start returning 401, grab
fresh values.

## API

| Method | Path | Purpose |
| --- | --- | --- |
| GET  | `/api/recipes` | List stored recipes |
| GET  | `/api/recipes/{id}` | Full recipe with ingredients |
| POST | `/api/recipes/generate` | `{prompt, servings, save}` → Claude-generated recipe |
| POST | `/api/match` | `{recipe_id}` → per-ingredient Safeway candidates |
| POST | `/api/cart/add` | `{items:[{product_id, quantity}]}` → push to cart |

## Caveats

- The Safeway client targets the `safeway.com` banner. Other Albertsons
  banners (Vons, Albertsons, Pavilions) use the same platform — change
  `SAFEWAY_BANNER` and `SAFEWAY_API_BASE` if needed.
- Endpoints can and do change without notice. Treat the client as fragile.
- Product matching is best-effort; the UI asks you to confirm each pick.
- This project is personal-use tooling. Respect Safeway's ToS.
