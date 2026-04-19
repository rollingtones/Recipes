import json
import sqlite3
from contextlib import contextmanager
from pathlib import Path

DB_PATH = Path(__file__).resolve().parent.parent / "data" / "recipes.db"


def init_db() -> None:
    DB_PATH.parent.mkdir(exist_ok=True)
    with connect() as conn:
        conn.executescript(
            """
            CREATE TABLE IF NOT EXISTS recipes (
                id           INTEGER PRIMARY KEY AUTOINCREMENT,
                name         TEXT NOT NULL UNIQUE,
                description  TEXT,
                servings     INTEGER DEFAULT 4,
                instructions TEXT,
                ingredients  TEXT NOT NULL,  -- JSON array of {name, quantity, unit}
                source       TEXT DEFAULT 'seed',
                created_at   TIMESTAMP DEFAULT CURRENT_TIMESTAMP
            );
            """
        )
    seed_if_empty()


@contextmanager
def connect():
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row
    try:
        yield conn
        conn.commit()
    finally:
        conn.close()


SEED_RECIPES = [
    {
        "name": "Chicken Tikka Masala Curry",
        "description": "Creamy tomato-based Indian curry with tender chicken.",
        "servings": 4,
        "instructions": (
            "1. Marinate chicken in yogurt and spices for 30 min.\n"
            "2. Sear chicken in a hot pan, set aside.\n"
            "3. Saute onion, garlic, ginger; add tomato puree and spices.\n"
            "4. Simmer with cream, return chicken, cook 15 min.\n"
            "5. Serve with basmati rice and cilantro."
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
            {"name": "ground cumin", "quantity": 1, "unit": "tbsp"},
            {"name": "paprika", "quantity": 1, "unit": "tbsp"},
            {"name": "basmati rice", "quantity": 2, "unit": "cup"},
            {"name": "cilantro", "quantity": 1, "unit": "bunch"},
        ],
    },
    {
        "name": "Thai Green Curry",
        "description": "Aromatic coconut curry with vegetables and chicken.",
        "servings": 4,
        "instructions": (
            "1. Saute green curry paste in coconut oil.\n"
            "2. Add chicken, brown lightly.\n"
            "3. Pour in coconut milk and fish sauce; simmer.\n"
            "4. Add bell peppers and bamboo shoots; cook 10 min.\n"
            "5. Finish with thai basil; serve over jasmine rice."
        ),
        "ingredients": [
            {"name": "chicken breast", "quantity": 1, "unit": "lb"},
            {"name": "coconut milk", "quantity": 27, "unit": "oz"},
            {"name": "green curry paste", "quantity": 3, "unit": "tbsp"},
            {"name": "fish sauce", "quantity": 2, "unit": "tbsp"},
            {"name": "red bell pepper", "quantity": 1, "unit": "each"},
            {"name": "bamboo shoots", "quantity": 8, "unit": "oz"},
            {"name": "thai basil", "quantity": 1, "unit": "bunch"},
            {"name": "jasmine rice", "quantity": 2, "unit": "cup"},
            {"name": "lime", "quantity": 2, "unit": "each"},
        ],
    },
    {
        "name": "Spaghetti Bolognese",
        "description": "Classic Italian meat sauce over pasta.",
        "servings": 4,
        "instructions": (
            "1. Brown ground beef with onion, carrot, celery.\n"
            "2. Deglaze with red wine; add crushed tomatoes and herbs.\n"
            "3. Simmer 45 min.\n"
            "4. Toss with cooked spaghetti; top with parmesan."
        ),
        "ingredients": [
            {"name": "ground beef", "quantity": 1, "unit": "lb"},
            {"name": "spaghetti", "quantity": 1, "unit": "lb"},
            {"name": "crushed tomatoes", "quantity": 28, "unit": "oz"},
            {"name": "yellow onion", "quantity": 1, "unit": "each"},
            {"name": "carrot", "quantity": 2, "unit": "each"},
            {"name": "celery", "quantity": 2, "unit": "stalk"},
            {"name": "garlic", "quantity": 4, "unit": "clove"},
            {"name": "parmesan cheese", "quantity": 4, "unit": "oz"},
            {"name": "dried oregano", "quantity": 1, "unit": "tbsp"},
        ],
    },
]


def seed_if_empty() -> None:
    with connect() as conn:
        count = conn.execute("SELECT COUNT(*) AS c FROM recipes").fetchone()["c"]
        if count:
            return
        for r in SEED_RECIPES:
            conn.execute(
                "INSERT INTO recipes (name, description, servings, instructions, ingredients, source) "
                "VALUES (?, ?, ?, ?, ?, 'seed')",
                (
                    r["name"],
                    r["description"],
                    r["servings"],
                    r["instructions"],
                    json.dumps(r["ingredients"]),
                ),
            )


def list_recipes() -> list[dict]:
    with connect() as conn:
        rows = conn.execute(
            "SELECT id, name, description, servings, source FROM recipes ORDER BY created_at DESC"
        ).fetchall()
        return [dict(r) for r in rows]


def get_recipe(recipe_id: int) -> dict | None:
    with connect() as conn:
        row = conn.execute("SELECT * FROM recipes WHERE id = ?", (recipe_id,)).fetchone()
        if not row:
            return None
        data = dict(row)
        data["ingredients"] = json.loads(data["ingredients"])
        return data


def insert_recipe(recipe: dict, source: str = "ai") -> int:
    with connect() as conn:
        cur = conn.execute(
            "INSERT INTO recipes (name, description, servings, instructions, ingredients, source) "
            "VALUES (?, ?, ?, ?, ?, ?)",
            (
                recipe["name"],
                recipe.get("description", ""),
                recipe.get("servings", 4),
                recipe.get("instructions", ""),
                json.dumps(recipe["ingredients"]),
                source,
            ),
        )
        return cur.lastrowid
