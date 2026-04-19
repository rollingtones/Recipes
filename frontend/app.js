const api = (path, opts) => fetch(path, opts).then(async (r) => {
  if (!r.ok) throw new Error((await r.text()) || r.statusText);
  return r.json();
});

const els = {
  recipeList: document.getElementById("recipe-list"),
  detail: document.getElementById("recipe-detail"),
  detailName: document.getElementById("detail-name"),
  detailDesc: document.getElementById("detail-desc"),
  detailServings: document.getElementById("detail-servings"),
  detailIngredients: document.getElementById("detail-ingredients"),
  detailInstructions: document.getElementById("detail-instructions"),
  matchBtn: document.getElementById("match-btn"),
  matchPanel: document.getElementById("match-panel"),
  matchList: document.getElementById("match-list"),
  cartBtn: document.getElementById("cart-btn"),
  cartResult: document.getElementById("cart-result"),
};

let currentRecipe = null;
let currentMatches = [];

async function refreshRecipes() {
  const recipes = await api("/api/recipes");
  els.recipeList.innerHTML = "";
  for (const r of recipes) {
    const li = document.createElement("li");
    li.innerHTML = `<span><strong>${r.name}</strong> <span class="hint">— ${r.description || ""}</span></span>
      <span class="badge ${r.source === "ai" ? "ai" : ""}">${r.source}</span>`;
    li.addEventListener("click", () => showRecipe(r.id));
    els.recipeList.appendChild(li);
  }
}

async function showRecipe(id) {
  currentRecipe = await api(`/api/recipes/${id}`);
  els.detail.classList.remove("hidden");
  els.matchPanel.classList.add("hidden");
  els.detailName.textContent = currentRecipe.name;
  els.detailDesc.textContent = currentRecipe.description || "";
  els.detailServings.textContent = currentRecipe.servings;
  els.detailIngredients.innerHTML = currentRecipe.ingredients
    .map((i) => `<li>${i.quantity} ${i.unit} ${i.name}</li>`)
    .join("");
  els.detailInstructions.textContent = currentRecipe.instructions || "";
  els.detail.scrollIntoView({ behavior: "smooth" });
}

document.getElementById("generate-form").addEventListener("submit", async (e) => {
  e.preventDefault();
  const prompt = document.getElementById("gen-prompt").value;
  const servings = parseInt(document.getElementById("gen-servings").value, 10);
  const btn = e.target.querySelector("button");
  btn.disabled = true;
  btn.textContent = "Generating…";
  try {
    await api("/api/recipes/generate", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ prompt, servings, save: true }),
    });
    document.getElementById("gen-prompt").value = "";
    await refreshRecipes();
  } catch (err) {
    alert("Generation failed: " + err.message);
  } finally {
    btn.disabled = false;
    btn.textContent = "Generate with Claude";
  }
});

els.matchBtn.addEventListener("click", async () => {
  if (!currentRecipe) return;
  els.matchBtn.disabled = true;
  els.matchBtn.textContent = "Searching Safeway…";
  els.cartResult.innerHTML = "";
  try {
    const result = await api("/api/match", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ recipe_id: currentRecipe.id, use_ai_search_terms: false }),
    });
    currentMatches = result.matches;
    renderMatches();
    els.matchPanel.classList.remove("hidden");
    els.matchPanel.scrollIntoView({ behavior: "smooth" });
  } catch (err) {
    alert("Match failed: " + err.message);
  } finally {
    els.matchBtn.disabled = false;
    els.matchBtn.textContent = "Find at Safeway";
  }
});

function renderMatches() {
  els.matchList.innerHTML = "";
  currentMatches.forEach((m, idx) => {
    const row = document.createElement("div");
    row.className = "match-row";
    const ing = m.ingredient;
    row.innerHTML = `<h4>${ing.name} <span class="quantity">(${ing.quantity} ${ing.unit})</span></h4>`;
    if (m.error) {
      row.innerHTML += `<div class="error">Search error: ${m.error}</div>`;
    }
    if (!m.candidates.length) {
      row.innerHTML += `<div class="hint">No products found for "${m.search_term}".</div>`;
    } else {
      const group = document.createElement("div");
      group.className = "candidates";
      const radioName = `ing-${idx}`;
      const noneId = `${radioName}-none`;
      const noneLabel = document.createElement("label");
      noneLabel.innerHTML = `<input type="radio" name="${radioName}" id="${noneId}" value=""> <em>Skip this ingredient</em>`;
      group.appendChild(noneLabel);
      m.candidates.forEach((p, pIdx) => {
        const label = document.createElement("label");
        const priceText = p.price ? `$${p.price}${p.size ? ` / ${p.size}` : ""}` : "";
        label.innerHTML = `
          <input type="radio" name="${radioName}" value="${p.id}" ${pIdx === 0 ? "checked" : ""}>
          <span>${p.brand ? p.brand + " — " : ""}${p.name || "(unnamed)"}</span>
          <span class="price">${priceText}</span>`;
        group.appendChild(label);
      });
      row.appendChild(group);
    }
    els.matchList.appendChild(row);
  });
}

els.cartBtn.addEventListener("click", async () => {
  const items = [];
  currentMatches.forEach((m, idx) => {
    const checked = document.querySelector(`input[name="ing-${idx}"]:checked`);
    if (checked && checked.value) {
      items.push({ product_id: checked.value, quantity: 1 });
    }
  });
  if (!items.length) {
    els.cartResult.innerHTML = `<div class="error">Nothing selected.</div>`;
    return;
  }
  els.cartBtn.disabled = true;
  els.cartBtn.textContent = "Adding…";
  try {
    const res = await api("/api/cart/add", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ items }),
    });
    els.cartResult.innerHTML = `<div class="success">Added ${res.count} item(s) to your Safeway cart.</div>`;
  } catch (err) {
    els.cartResult.innerHTML = `<div class="error">Cart add failed: ${err.message}</div>`;
  } finally {
    els.cartBtn.disabled = false;
    els.cartBtn.textContent = "Add selected to Safeway cart";
  }
});

refreshRecipes();
