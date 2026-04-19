"""Client for Safeway's unofficial internal xapi.

Safeway has no public cart API. This wraps the same endpoints the safeway.com
web app uses. Authentication requires values a user extracts from their
logged-in browser session (DevTools > Network > any /abs/pub/xapi request):
  - OCP-APIM-Subscription-Key header
  - SWY_SSO_TOKEN cookie (or equivalent bearer token)
  - Store ID

These can change; if calls start 401'ing, re-capture them.
"""
import os
from dataclasses import dataclass

import httpx


@dataclass
class SafewayCreds:
    ocp_apim_key: str
    sso_token: str
    store_id: str
    banner: str = "safeway"
    api_base: str = "https://www.safeway.com/abs/pub"

    @classmethod
    def from_env(cls) -> "SafewayCreds":
        missing = [
            k for k in ("SAFEWAY_OCP_APIM_KEY", "SAFEWAY_SWY_SSO_TOKEN", "SAFEWAY_STORE_ID")
            if not os.environ.get(k)
        ]
        if missing:
            raise RuntimeError(f"Missing Safeway env vars: {', '.join(missing)}")
        return cls(
            ocp_apim_key=os.environ["SAFEWAY_OCP_APIM_KEY"],
            sso_token=os.environ["SAFEWAY_SWY_SSO_TOKEN"],
            store_id=os.environ["SAFEWAY_STORE_ID"],
            banner=os.environ.get("SAFEWAY_BANNER", "safeway"),
            api_base=os.environ.get("SAFEWAY_API_BASE", "https://www.safeway.com/abs/pub"),
        )


class SafewayClient:
    def __init__(self, creds: SafewayCreds | None = None):
        self.creds = creds or SafewayCreds.from_env()
        self._http = httpx.Client(
            timeout=20.0,
            headers={
                "OCP-APIM-Subscription-Key": self.creds.ocp_apim_key,
                "Authorization": f"Bearer {self.creds.sso_token}",
                "X-SWY_banner": self.creds.banner,
                "X-SWY_version": "1.1",
                "Accept": "application/json",
                "Content-Type": "application/json",
                "User-Agent": "recipes-to-cart/1.0",
            },
            cookies={"SWY_SSO_TOKEN": self.creds.sso_token},
        )

    def close(self) -> None:
        self._http.close()

    def search(self, term: str, limit: int = 5) -> list[dict]:
        """Search the store catalog; returns a normalized list of products."""
        url = f"{self.creds.api_base}/xapi/v1/search/products"
        params = {
            "request-id": "recipes-to-cart",
            "url": "https://www.safeway.com",
            "pagesize": limit,
            "page": 1,
            "rank": "bestmatch",
            "q": term,
            "store_id": self.creds.store_id,
            "banner": self.creds.banner,
        }
        r = self._http.get(url, params=params)
        r.raise_for_status()
        payload = r.json()
        docs = (
            payload.get("response", {}).get("docs")
            or payload.get("primaryProducts", {}).get("response", {}).get("docs")
            or []
        )
        return [self._normalize(d) for d in docs[:limit]]

    @staticmethod
    def _normalize(doc: dict) -> dict:
        return {
            "id": doc.get("pid") or doc.get("id") or doc.get("productId"),
            "name": doc.get("name") or doc.get("title"),
            "brand": doc.get("brand") or doc.get("brandName"),
            "price": doc.get("price") or doc.get("basePrice"),
            "unit_price": doc.get("unitPrice"),
            "size": doc.get("size") or doc.get("unitOfMeasure"),
            "image": doc.get("imageUrl") or doc.get("image"),
        }

    def add_to_cart(self, items: list[dict]) -> dict:
        """Add items to the user's cart.

        `items` is a list of {product_id, quantity}. Safeway's cart endpoint
        accepts bulk updates via cart-items.
        """
        url = f"{self.creds.api_base}/xapi/v1/cart/v2/cart-items"
        body = {
            "storeId": self.creds.store_id,
            "items": [
                {
                    "pid": i["product_id"],
                    "qty": i.get("quantity", 1),
                    "uom": i.get("uom", "EA"),
                }
                for i in items
            ],
        }
        r = self._http.post(url, json=body)
        r.raise_for_status()
        return r.json()
