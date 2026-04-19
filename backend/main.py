"""FastAPI app: browse recipes, generate with AI, match to Safeway, push to cart."""
import os
from pathlib import Path

from dotenv import load_dotenv
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from fastapi.staticfiles import StaticFiles
from pydantic import BaseModel

from . import ai, db
from .safeway import SafewayClient

load_dotenv()

app = FastAPI(title="Recipes to Safeway Cart")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.on_event("startup")
def startup() -> None:
    db.init_db()


# ---------- Recipe endpoints ----------

class GenerateRequest(BaseModel):
    prompt: str
    servings: int = 4
    save: bool = True


@app.get("/api/recipes")
def list_recipes() -> list[dict]:
    return db.list_recipes()


@app.get("/api/recipes/{recipe_id}")
def get_recipe(recipe_id: int) -> dict:
    recipe = db.get_recipe(recipe_id)
    if not recipe:
        raise HTTPException(404, "Recipe not found")
    return recipe


@app.post("/api/recipes/generate")
def generate_recipe(req: GenerateRequest) -> dict:
    try:
        recipe = ai.generate_recipe(req.prompt, req.servings)
    except Exception as e:
        raise HTTPException(502, f"AI generation failed: {e}")
    if req.save:
        recipe_id = db.insert_recipe(recipe, source="ai")
        recipe["id"] = recipe_id
    return recipe


# ---------- Safeway matching / cart endpoints ----------

class MatchRequest(BaseModel):
    recipe_id: int
    use_ai_search_terms: bool = False


@app.post("/api/match")
def match_ingredients(req: MatchRequest) -> dict:
    """For each ingredient, return top Safeway product candidates."""
    recipe = db.get_recipe(req.recipe_id)
    if not recipe:
        raise HTTPException(404, "Recipe not found")
    try:
        sw = SafewayClient()
    except RuntimeError as e:
        raise HTTPException(400, str(e))

    results = []
    try:
        for ing in recipe["ingredients"]:
            term = ing["name"]
            if req.use_ai_search_terms:
                try:
                    term = ai.refine_search_term(ing["name"])
                except Exception:
                    pass
            try:
                products = sw.search(term, limit=5)
            except Exception as e:
                products = []
                error = str(e)
            else:
                error = None
            results.append(
                {
                    "ingredient": ing,
                    "search_term": term,
                    "candidates": products,
                    "error": error,
                }
            )
    finally:
        sw.close()

    return {"recipe": {"id": recipe["id"], "name": recipe["name"]}, "matches": results}


class CartItem(BaseModel):
    product_id: str
    quantity: int = 1
    uom: str = "EA"


class CartRequest(BaseModel):
    items: list[CartItem]


@app.post("/api/cart/add")
def add_to_cart(req: CartRequest) -> dict:
    if not req.items:
        raise HTTPException(400, "No items supplied")
    try:
        sw = SafewayClient()
    except RuntimeError as e:
        raise HTTPException(400, str(e))
    try:
        result = sw.add_to_cart([i.model_dump() for i in req.items])
    except Exception as e:
        raise HTTPException(502, f"Safeway cart add failed: {e}")
    finally:
        sw.close()
    return {"ok": True, "response": result, "count": len(req.items)}


# ---------- Static frontend ----------

frontend_dir = Path(__file__).resolve().parent.parent / "frontend"
if frontend_dir.exists():
    app.mount("/", StaticFiles(directory=frontend_dir, html=True), name="frontend")
