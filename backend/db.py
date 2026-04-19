"""SQLite schema + helpers for the social recipe app.

Tables:
  users       — accounts
  recipes     — extracted or user-created recipes
  reviews     — structured 'I made it' reviews
  follows     — social graph
  saves       — user's saved recipes (library)
"""
import json
import sqlite3
from contextlib import contextmanager
from pathlib import Path

DB_PATH = Path(__file__).resolve().parent.parent / "data" / "recipes.db"


@contextmanager
def connect():
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row
    conn.execute("PRAGMA foreign_keys = ON")
    try:
        yield conn
        conn.commit()
    finally:
        conn.close()


def init_db() -> None:
    DB_PATH.parent.mkdir(exist_ok=True)
    with connect() as conn:
        conn.executescript(
            """
            CREATE TABLE IF NOT EXISTS users (
                id            INTEGER PRIMARY KEY AUTOINCREMENT,
                handle        TEXT NOT NULL UNIQUE,
                display_name  TEXT NOT NULL,
                avatar_url    TEXT,
                bio           TEXT,
                created_at    TIMESTAMP DEFAULT CURRENT_TIMESTAMP
            );

            CREATE TABLE IF NOT EXISTS recipes (
                id               INTEGER PRIMARY KEY AUTOINCREMENT,
                name             TEXT NOT NULL,
                description      TEXT,
                servings         INTEGER DEFAULT 4,
                instructions     TEXT,
                ingredients      TEXT NOT NULL,
                creator_handle   TEXT,       -- @handle on source platform
                video_url        TEXT UNIQUE,
                video_platform   TEXT,       -- tiktok | instagram | youtube | web
                hero_image       TEXT,
                claimed_time_min INTEGER,
                claimed_difficulty TEXT,     -- easy | medium | hard
                cuisine          TEXT,
                tags             TEXT,       -- JSON array of strings
                trend_score      REAL DEFAULT 0,
                source           TEXT DEFAULT 'seed',
                created_at       TIMESTAMP DEFAULT CURRENT_TIMESTAMP
            );

            CREATE TABLE IF NOT EXISTS reviews (
                id                INTEGER PRIMARY KEY AUTOINCREMENT,
                user_id           INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
                recipe_id         INTEGER NOT NULL REFERENCES recipes(id) ON DELETE CASCADE,
                rating            INTEGER NOT NULL CHECK (rating BETWEEN 1 AND 5),
                would_remake      INTEGER NOT NULL,    -- 0/1
                worked_as_written INTEGER,             -- 0/1/NULL
                actual_time_min   INTEGER,
                actual_difficulty TEXT,
                notes             TEXT,
                photo_url         TEXT,
                created_at        TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                UNIQUE(user_id, recipe_id)
            );

            CREATE TABLE IF NOT EXISTS follows (
                follower_id  INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
                followee_id  INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
                created_at   TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                PRIMARY KEY (follower_id, followee_id),
                CHECK (follower_id != followee_id)
            );

            CREATE TABLE IF NOT EXISTS saves (
                user_id     INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
                recipe_id   INTEGER NOT NULL REFERENCES recipes(id) ON DELETE CASCADE,
                created_at  TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                PRIMARY KEY (user_id, recipe_id)
            );

            CREATE INDEX IF NOT EXISTS idx_reviews_recipe ON reviews(recipe_id);
            CREATE INDEX IF NOT EXISTS idx_recipes_trend ON recipes(trend_score DESC);
            """
        )
    seed_if_empty()


# ---------- seed content ----------

SEED_USERS = [
    {"handle": "chefmaya", "display_name": "Maya Patel", "bio": "Home cook. Curry enthusiast."},
    {"handle": "tiktok_pasta", "display_name": "Luca Romano", "bio": "Rome to Brooklyn. Pasta daily."},
    {"handle": "30minmeals", "display_name": "Sam Okafor", "bio": "Weeknight dinners, no nonsense."},
]

SEED_RECIPES = [
    {
        "name": "Viral Tiktok Feta Pasta",
        "description": "Baked feta, tomatoes, and pasta. Yes, that one.",
        "servings": 4,
        "instructions": (
            "1. 400F oven. Bake cherry tomatoes + block of feta in olive oil 30 min.\n"
            "2. Cook pasta. Save 1/2 cup pasta water.\n"
            "3. Smash feta and tomatoes. Add garlic, basil, pasta water, pasta.\n"
            "4. Toss. Eat."
        ),
        "ingredients": [
            {"name": "cherry tomatoes", "quantity": 2, "unit": "pint"},
            {"name": "block feta", "quantity": 8, "unit": "oz"},
            {"name": "olive oil", "quantity": 0.33, "unit": "cup"},
            {"name": "garlic", "quantity": 4, "unit": "clove"},
            {"name": "fresh basil", "quantity": 1, "unit": "bunch"},
            {"name": "short pasta", "quantity": 1, "unit": "lb"},
        ],
        "creator_handle": "tiktok_pasta",
        "video_url": "https://www.tiktok.com/@example/video/1",
        "video_platform": "tiktok",
        "hero_image": "https://images.unsplash.com/photo-1563379091339-03b21ab4a4f8?w=1200",
        "claimed_time_min": 40,
        "claimed_difficulty": "easy",
        "cuisine": "Italian",
        "tags": ["viral", "vegetarian", "pasta", "one-pan"],
        "trend_score": 98.2,
    },
    {
        "name": "Chicken Tikka Masala",
        "description": "Creamy tomato-based Indian curry with tender chicken.",
        "servings": 4,
        "instructions": (
            "1. Marinate chicken in yogurt + spices 30 min.\n"
            "2. Sear chicken, set aside.\n"
            "3. Saute onion, garlic, ginger. Add tomato puree + spices.\n"
            "4. Cream + chicken. Simmer 15 min.\n"
            "5. Serve over basmati rice."
        ),
        "ingredients": [
            {"name": "boneless chicken thighs", "quantity": 1.5, "unit": "lb"},
            {"name": "plain yogurt", "quantity": 1, "unit": "cup"},
            {"name": "heavy cream", "quantity": 1, "unit": "cup"},
            {"name": "crushed tomatoes", "quantity": 28, "unit": "oz"},
            {"name": "yellow onion", "quantity": 1, "unit": "each"},
            {"name": "garlic", "quantity": 6, "unit": "clove"},
            {"name": "fresh ginger", "quantity": 2, "unit": "tbsp"},
            {"name": "garam masala", "quantity": 2, "unit": "tbsp"},
            {"name": "basmati rice", "quantity": 2, "unit": "cup"},
        ],
        "creator_handle": "chefmaya",
        "video_url": "https://www.instagram.com/reel/example2",
        "video_platform": "instagram",
        "hero_image": "https://images.unsplash.com/photo-1565557623262-b51c2513a641?w=1200",
        "claimed_time_min": 45,
        "claimed_difficulty": "medium",
        "cuisine": "Indian",
        "tags": ["curry", "weeknight", "indian"],
        "trend_score": 94.6,
    },
    {
        "name": "Crispy Gochujang Chicken",
        "description": "Sweet-spicy Korean-style crispy chicken thighs, 30 minutes flat.",
        "servings": 2,
        "instructions": (
            "1. Pat chicken dry, season heavily.\n"
            "2. Sear skin-side down 10 min until deeply golden.\n"
            "3. Flip, cook 8 min. Remove.\n"
            "4. In pan: gochujang + honey + soy + rice vinegar. Reduce.\n"
            "5. Glaze chicken. Top with scallion + sesame."
        ),
        "ingredients": [
            {"name": "bone-in chicken thighs", "quantity": 4, "unit": "each"},
            {"name": "gochujang", "quantity": 3, "unit": "tbsp"},
            {"name": "honey", "quantity": 2, "unit": "tbsp"},
            {"name": "soy sauce", "quantity": 2, "unit": "tbsp"},
            {"name": "rice vinegar", "quantity": 1, "unit": "tbsp"},
            {"name": "scallions", "quantity": 3, "unit": "each"},
            {"name": "sesame seeds", "quantity": 1, "unit": "tbsp"},
        ],
        "creator_handle": "30minmeals",
        "video_url": "https://www.youtube.com/shorts/example3",
        "video_platform": "youtube",
        "hero_image": "https://images.unsplash.com/photo-1604908176997-125f25cc6f3d?w=1200",
        "claimed_time_min": 30,
        "claimed_difficulty": "easy",
        "cuisine": "Korean",
        "tags": ["weeknight", "spicy", "under-30"],
        "trend_score": 91.1,
    },
    {
        "name": "One-Pot Lemon Orzo",
        "description": "Bright, lemony, creamy orzo with spinach. 20-min dinner.",
        "servings": 4,
        "instructions": (
            "1. Toast orzo in butter 2 min.\n"
            "2. Add broth, simmer 10 min stirring often.\n"
            "3. Fold in lemon, parmesan, spinach until wilted.\n"
            "4. Black pepper, flaky salt, serve."
        ),
        "ingredients": [
            {"name": "orzo pasta", "quantity": 1.5, "unit": "cup"},
            {"name": "chicken broth", "quantity": 4, "unit": "cup"},
            {"name": "butter", "quantity": 3, "unit": "tbsp"},
            {"name": "lemon", "quantity": 1, "unit": "each"},
            {"name": "parmesan cheese", "quantity": 3, "unit": "oz"},
            {"name": "baby spinach", "quantity": 5, "unit": "oz"},
        ],
        "creator_handle": "30minmeals",
        "video_url": "https://www.tiktok.com/@example/video/4",
        "video_platform": "tiktok",
        "hero_image": "https://images.unsplash.com/photo-1473093295043-cdd812d0e601?w=1200",
        "claimed_time_min": 20,
        "claimed_difficulty": "easy",
        "cuisine": "Italian",
        "tags": ["under-30", "vegetarian", "one-pot"],
        "trend_score": 87.3,
    },
]

SEED_REVIEWS = [
    {"user": "chefmaya", "recipe_idx": 0, "rating": 4, "would_remake": 1, "worked_as_written": 1,
     "actual_time_min": 45, "notes": "Better with sun-dried tomatoes added at the end."},
    {"user": "30minmeals", "recipe_idx": 0, "rating": 5, "would_remake": 1, "worked_as_written": 1,
     "actual_time_min": 40, "notes": "Viral for a reason. Doubled the garlic."},
    {"user": "tiktok_pasta", "recipe_idx": 1, "rating": 5, "would_remake": 1, "worked_as_written": 1,
     "actual_time_min": 50, "notes": "Restaurant quality. Let it marinate overnight."},
    {"user": "chefmaya", "recipe_idx": 2, "rating": 5, "would_remake": 1, "worked_as_written": 1,
     "actual_time_min": 28, "notes": "Weeknight hall of fame."},
]


def seed_if_empty() -> None:
    with connect() as conn:
        if conn.execute("SELECT COUNT(*) c FROM users").fetchone()["c"]:
            return
        for u in SEED_USERS:
            conn.execute(
                "INSERT INTO users (handle, display_name, bio) VALUES (?, ?, ?)",
                (u["handle"], u["display_name"], u["bio"]),
            )
        for r in SEED_RECIPES:
            conn.execute(
                """INSERT INTO recipes
                   (name, description, servings, instructions, ingredients,
                    creator_handle, video_url, video_platform, hero_image,
                    claimed_time_min, claimed_difficulty, cuisine, tags, trend_score, source)
                   VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'seed')""",
                (
                    r["name"], r["description"], r["servings"], r["instructions"],
                    json.dumps(r["ingredients"]), r["creator_handle"], r["video_url"],
                    r["video_platform"], r["hero_image"], r["claimed_time_min"],
                    r["claimed_difficulty"], r["cuisine"], json.dumps(r["tags"]),
                    r["trend_score"],
                ),
            )
        for rev in SEED_REVIEWS:
            user_id = conn.execute(
                "SELECT id FROM users WHERE handle=?", (rev["user"],)
            ).fetchone()["id"]
            recipe_id = rev["recipe_idx"] + 1
            conn.execute(
                """INSERT INTO reviews
                   (user_id, recipe_id, rating, would_remake, worked_as_written,
                    actual_time_min, notes)
                   VALUES (?, ?, ?, ?, ?, ?, ?)""",
                (user_id, recipe_id, rev["rating"], rev["would_remake"],
                 rev["worked_as_written"], rev["actual_time_min"], rev["notes"]),
            )


# ---------- queries ----------

def _recipe_row_to_dict(row: sqlite3.Row, stats: dict | None = None) -> dict:
    d = dict(row)
    d["ingredients"] = json.loads(d["ingredients"])
    d["tags"] = json.loads(d["tags"]) if d.get("tags") else []
    if stats:
        d.update(stats)
    return d


def _recipe_stats(conn, recipe_id: int) -> dict:
    row = conn.execute(
        """SELECT AVG(rating) avg_rating,
                  COUNT(*) review_count,
                  AVG(would_remake)*100 remake_pct
           FROM reviews WHERE recipe_id = ?""",
        (recipe_id,),
    ).fetchone()
    return {
        "avg_rating": round(row["avg_rating"], 2) if row["avg_rating"] else None,
        "review_count": row["review_count"] or 0,
        "remake_pct": round(row["remake_pct"], 0) if row["remake_pct"] is not None else None,
    }


def list_trending(limit: int = 20) -> list[dict]:
    with connect() as conn:
        rows = conn.execute(
            "SELECT * FROM recipes ORDER BY trend_score DESC LIMIT ?",
            (limit,),
        ).fetchall()
        return [_recipe_row_to_dict(r, _recipe_stats(conn, r["id"])) for r in rows]


def list_top_rated(limit: int = 20) -> list[dict]:
    with connect() as conn:
        rows = conn.execute(
            """SELECT r.*, AVG(rv.rating) avg_rating, COUNT(rv.id) rc
               FROM recipes r LEFT JOIN reviews rv ON rv.recipe_id = r.id
               GROUP BY r.id
               HAVING rc >= 1
               ORDER BY avg_rating DESC, rc DESC
               LIMIT ?""",
            (limit,),
        ).fetchall()
        return [_recipe_row_to_dict(r, _recipe_stats(conn, r["id"])) for r in rows]


def get_recipe(recipe_id: int) -> dict | None:
    with connect() as conn:
        row = conn.execute("SELECT * FROM recipes WHERE id=?", (recipe_id,)).fetchone()
        if not row:
            return None
        return _recipe_row_to_dict(row, _recipe_stats(conn, recipe_id))


def search_recipes(query: str, limit: int = 20) -> list[dict]:
    q = f"%{query.lower()}%"
    with connect() as conn:
        rows = conn.execute(
            """SELECT * FROM recipes
               WHERE LOWER(name) LIKE ? OR LOWER(cuisine) LIKE ? OR LOWER(tags) LIKE ?
               ORDER BY trend_score DESC LIMIT ?""",
            (q, q, q, limit),
        ).fetchall()
        return [_recipe_row_to_dict(r, _recipe_stats(conn, r["id"])) for r in rows]


def insert_recipe(recipe: dict, source: str = "extracted") -> int:
    with connect() as conn:
        cur = conn.execute(
            """INSERT INTO recipes
               (name, description, servings, instructions, ingredients,
                creator_handle, video_url, video_platform, hero_image,
                claimed_time_min, claimed_difficulty, cuisine, tags, trend_score, source)
               VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)""",
            (
                recipe["name"],
                recipe.get("description", ""),
                recipe.get("servings", 4),
                recipe.get("instructions", ""),
                json.dumps(recipe["ingredients"]),
                recipe.get("creator_handle"),
                recipe.get("video_url"),
                recipe.get("video_platform"),
                recipe.get("hero_image"),
                recipe.get("claimed_time_min"),
                recipe.get("claimed_difficulty"),
                recipe.get("cuisine"),
                json.dumps(recipe.get("tags", [])),
                recipe.get("trend_score", 0),
                source,
            ),
        )
        return cur.lastrowid


def list_reviews(recipe_id: int) -> list[dict]:
    with connect() as conn:
        rows = conn.execute(
            """SELECT rv.*, u.handle, u.display_name, u.avatar_url
               FROM reviews rv JOIN users u ON u.id = rv.user_id
               WHERE rv.recipe_id = ?
               ORDER BY rv.created_at DESC""",
            (recipe_id,),
        ).fetchall()
        return [dict(r) for r in rows]


def insert_review(user_id: int, recipe_id: int, payload: dict) -> int:
    with connect() as conn:
        cur = conn.execute(
            """INSERT INTO reviews
               (user_id, recipe_id, rating, would_remake, worked_as_written,
                actual_time_min, actual_difficulty, notes, photo_url)
               VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
               ON CONFLICT(user_id, recipe_id) DO UPDATE SET
                   rating=excluded.rating,
                   would_remake=excluded.would_remake,
                   worked_as_written=excluded.worked_as_written,
                   actual_time_min=excluded.actual_time_min,
                   actual_difficulty=excluded.actual_difficulty,
                   notes=excluded.notes,
                   photo_url=excluded.photo_url""",
            (
                user_id, recipe_id, payload["rating"], payload["would_remake"],
                payload.get("worked_as_written"), payload.get("actual_time_min"),
                payload.get("actual_difficulty"), payload.get("notes"),
                payload.get("photo_url"),
            ),
        )
        return cur.lastrowid


def get_user_by_handle(handle: str) -> dict | None:
    with connect() as conn:
        row = conn.execute("SELECT * FROM users WHERE handle=?", (handle,)).fetchone()
        return dict(row) if row else None


def list_user_reviews(user_id: int) -> list[dict]:
    with connect() as conn:
        rows = conn.execute(
            """SELECT rv.*, r.name recipe_name, r.hero_image
               FROM reviews rv JOIN recipes r ON r.id = rv.recipe_id
               WHERE rv.user_id = ? ORDER BY rv.created_at DESC""",
            (user_id,),
        ).fetchall()
        return [dict(r) for r in rows]


def toggle_follow(follower_id: int, followee_id: int) -> bool:
    with connect() as conn:
        existing = conn.execute(
            "SELECT 1 FROM follows WHERE follower_id=? AND followee_id=?",
            (follower_id, followee_id),
        ).fetchone()
        if existing:
            conn.execute(
                "DELETE FROM follows WHERE follower_id=? AND followee_id=?",
                (follower_id, followee_id),
            )
            return False
        conn.execute(
            "INSERT INTO follows (follower_id, followee_id) VALUES (?, ?)",
            (follower_id, followee_id),
        )
        return True


def toggle_save(user_id: int, recipe_id: int) -> bool:
    with connect() as conn:
        existing = conn.execute(
            "SELECT 1 FROM saves WHERE user_id=? AND recipe_id=?",
            (user_id, recipe_id),
        ).fetchone()
        if existing:
            conn.execute(
                "DELETE FROM saves WHERE user_id=? AND recipe_id=?",
                (user_id, recipe_id),
            )
            return False
        conn.execute(
            "INSERT INTO saves (user_id, recipe_id) VALUES (?, ?)",
            (user_id, recipe_id),
        )
        return True
