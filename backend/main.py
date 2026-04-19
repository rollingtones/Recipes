"""FastAPI app: social recipe network.

Auth is intentionally minimal — an X-User-Handle header identifies the caller.
Swap for Sign in with Apple + JWTs when productionizing.
"""
import os
from pathlib import Path

from dotenv import load_dotenv
from fastapi import FastAPI, Header, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from fastapi.staticfiles import StaticFiles
from pydantic import BaseModel, Field

from . import ai, db, extraction

load_dotenv()

app = FastAPI(title="Social Recipes API", version="0.2.0")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.on_event("startup")
def startup() -> None:
    db.init_db()


def require_user(handle: str | None) -> dict:
    if not handle:
        raise HTTPException(401, "X-User-Handle header required")
    user = db.get_user_by_handle(handle)
    if not user:
        raise HTTPException(404, f"User @{handle} not found")
    return user


# ---------- feeds ----------

@app.get("/api/feed/trending")
def feed_trending(limit: int = 20) -> list[dict]:
    return db.list_trending(limit)


@app.get("/api/feed/top")
def feed_top(limit: int = 20) -> list[dict]:
    return db.list_top_rated(limit)


@app.get("/api/search")
def search(q: str, limit: int = 20) -> list[dict]:
    if not q.strip():
        return []
    return db.search_recipes(q.strip(), limit)


# ---------- recipes ----------

@app.get("/api/recipes/{recipe_id}")
def get_recipe(recipe_id: int) -> dict:
    recipe = db.get_recipe(recipe_id)
    if not recipe:
        raise HTTPException(404, "Recipe not found")
    recipe["reviews"] = db.list_reviews(recipe_id)
    return recipe


class GenerateRequest(BaseModel):
    prompt: str
    servings: int = 4


@app.post("/api/recipes/generate")
def generate(req: GenerateRequest) -> dict:
    try:
        recipe = ai.generate_recipe(req.prompt, req.servings)
    except Exception as e:
        raise HTTPException(502, f"AI generation failed: {e}")
    recipe_id = db.insert_recipe(recipe, source="ai")
    return db.get_recipe(recipe_id)


class ExtractRequest(BaseModel):
    url: str


@app.post("/api/recipes/extract")
def extract(req: ExtractRequest) -> dict:
    try:
        recipe = extraction.extract_from_url(req.url)
    except ValueError as e:
        raise HTTPException(422, str(e))
    except Exception as e:
        raise HTTPException(502, f"Extraction failed: {e}")
    recipe_id = db.insert_recipe(recipe, source="extracted")
    return db.get_recipe(recipe_id)


# ---------- reviews ----------

class ReviewRequest(BaseModel):
    rating: int = Field(ge=1, le=5)
    would_remake: bool
    worked_as_written: bool | None = None
    actual_time_min: int | None = None
    actual_difficulty: str | None = None
    notes: str | None = None
    photo_url: str | None = None


@app.post("/api/recipes/{recipe_id}/reviews")
def post_review(
    recipe_id: int,
    req: ReviewRequest,
    x_user_handle: str | None = Header(default=None),
) -> dict:
    user = require_user(x_user_handle)
    if not db.get_recipe(recipe_id):
        raise HTTPException(404, "Recipe not found")
    db.insert_review(user["id"], recipe_id, {
        "rating": req.rating,
        "would_remake": 1 if req.would_remake else 0,
        "worked_as_written": None if req.worked_as_written is None else int(req.worked_as_written),
        "actual_time_min": req.actual_time_min,
        "actual_difficulty": req.actual_difficulty,
        "notes": req.notes,
        "photo_url": req.photo_url,
    })
    return db.get_recipe(recipe_id) | {"reviews": db.list_reviews(recipe_id)}


# ---------- social ----------

@app.get("/api/users/{handle}")
def get_profile(handle: str) -> dict:
    user = db.get_user_by_handle(handle)
    if not user:
        raise HTTPException(404, "User not found")
    user["reviews"] = db.list_user_reviews(user["id"])
    return user


@app.post("/api/users/{handle}/follow")
def follow(handle: str, x_user_handle: str | None = Header(default=None)) -> dict:
    me = require_user(x_user_handle)
    target = db.get_user_by_handle(handle)
    if not target:
        raise HTTPException(404, "User not found")
    if me["id"] == target["id"]:
        raise HTTPException(400, "Cannot follow yourself")
    following = db.toggle_follow(me["id"], target["id"])
    return {"following": following}


@app.post("/api/recipes/{recipe_id}/save")
def save(recipe_id: int, x_user_handle: str | None = Header(default=None)) -> dict:
    me = require_user(x_user_handle)
    if not db.get_recipe(recipe_id):
        raise HTTPException(404, "Recipe not found")
    saved = db.toggle_save(me["id"], recipe_id)
    return {"saved": saved}


# ---------- static (legacy web UI) ----------

frontend_dir = Path(__file__).resolve().parent.parent / "frontend"
if frontend_dir.exists():
    app.mount("/", StaticFiles(directory=frontend_dir, html=True), name="frontend")
