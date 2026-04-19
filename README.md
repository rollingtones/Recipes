# Crumb

> *Recipes, rated by people who made them.*

Crumb is a social iOS app for social-media recipes. Paste a TikTok, Reel, or
YouTube Short; Crumb extracts the recipe, saves it to a public page, and lets
anyone who's actually cooked it leave a structured review — stars, would-remake
verdict, actual time, worked-as-written, photos, notes.

Think **Letterboxd for recipes**. The differentiator is social trust: views on
TikTok don't mean a recipe works. Reviews from people who cooked it do.

## Repo layout

```
backend/        FastAPI + SQLite API
  db.py         Schema + seed data (users, recipes, reviews, follows, saves)
  main.py       Endpoints: feeds, search, extract, review, social
  ai.py         Claude prompt → structured recipe
  extraction.py URL → structured recipe (stubbed fetcher; swap for yt-dlp + Whisper)
ios/
  project.yml   XcodeGen config
  Crumb/        Swift sources (SwiftUI, iOS 17+)
    App/        Entry point + tab root
    Design/     Theme (palette, typography, components)
    Models/     Codable types
    Networking/ APIClient
    Features/   Feed, RecipeDetail, Search, Add, Profile, LogCook
    Resources/  Assets.xcassets, Info.plist
data/           SQLite DB (gitignored)
```

## Backend

```bash
python -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env           # fill ANTHROPIC_API_KEY
uvicorn backend.main:app --reload --port 8000
```

Seeds three users (`chefmaya`, `tiktok_pasta`, `30minmeals`) and four
recipes with reviews so the app has content on first run.

### Key endpoints

| Method | Path | |
| --- | --- | --- |
| GET  | `/api/feed/trending?limit=20` | Trending recipes |
| GET  | `/api/feed/top?limit=20` | Top-rated recipes |
| GET  | `/api/search?q=…` | Search |
| GET  | `/api/recipes/{id}` | Full recipe + reviews |
| POST | `/api/recipes/extract` `{url}` | Extract a recipe from a social URL |
| POST | `/api/recipes/generate` `{prompt, servings}` | AI-draft a recipe |
| POST | `/api/recipes/{id}/reviews` | Post a structured review |
| POST | `/api/recipes/{id}/save` | Toggle save |
| GET  | `/api/users/{handle}` | Profile + cook log |
| POST | `/api/users/{handle}/follow` | Toggle follow |

Auth is a placeholder `X-User-Handle` header. Swap for Sign in with Apple +
JWT before anything real.

## iOS app

Requires Xcode 15+ and [XcodeGen](https://github.com/yonaskolb/XcodeGen)
(`brew install xcodegen`).

```bash
cd ios
xcodegen generate
open Crumb.xcodeproj
```

Run on an iOS 17 simulator. The app talks to `http://localhost:8000` by
default (see `Info.plist` `CRUMB_API_BASE`).

### Design system

- **Palette** — warm cream paper (`#FAF6EB`), ink (`#1C1917`), herb green
  (`#2E4F38`), ember clay (`#D1613A`).
- **Type** — New York serif for display, SF Pro for UI.
- **Motion** — soft shadows, rounded rects (`14 / 22 / 32`), generous
  whitespace.

All tokens live in `Crumb/Design/Theme.swift`.

### Screens

- **Feed** — editorial hero + horizontal rails of trending / top-rated.
- **Recipe Detail** — hero image, three-stat verdict bar (rating, % remake,
  time), ingredients, steps, reviews. "I made it" sheet posts a structured
  review.
- **Search** — debounced search over catalog with popular-tag pills.
- **Add** — paste a link (extraction) or describe a dish (AI generation).
- **Profile** — cook log as a photo grid.

## Roadmap (build in this order)

1. Real extraction pipeline in `extraction.py` — `yt-dlp` download, Groq
   Whisper for audio, Vision API for on-screen OCR, Claude for structuring.
2. Sign in with Apple + JWT.
3. Trending catalog ingestion worker (scheduled crawl of top food videos).
4. Shopping list + Instacart export.
5. Cook club groups (shared weekly recipe).
6. Pantry awareness (receipt scan + inventory).

## Caveats

- `extraction.py` ships a stub fetcher that relies only on the URL. Real
  extraction requires audio transcription + visual OCR, which add cost and
  latency. Wire them in before launch.
- Creator attribution + DMCA handling are not implemented — required before
  public launch.
- `NSAllowsArbitraryLoads` is on for dev (localhost HTTP). Remove for
  production.
