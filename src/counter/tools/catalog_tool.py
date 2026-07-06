import json
from pathlib import Path

_products: list[dict] | None = None
_DATA_DIR = Path("data")


def _load_products() -> list[dict]:
    global _products
    if _products is None:
        products_path = _DATA_DIR / "products.json"
        _products = json.loads(products_path.read_text())
    return _products


def search_products(query: str, category: str | None = None, max_results: int = 5) -> list[dict]:
    """Search the product catalog by keyword and optional category.

    Args:
        query: Search term to match against product names and descriptions.
        category: Optional category filter (e.g., "electronics", "clothing").
        max_results: Maximum number of results to return (default 5).

    Returns:
        List of matching products with id, name, category, price, and description.
    """
    products = _load_products()
    results = []
    query_lower = query.lower()
    for product in products:
        if category and product["category"].lower() != category.lower():
            continue
        if query_lower in product["name"].lower() or query_lower in product["description"].lower():
            results.append(product)
        if len(results) >= max_results:
            break
    return results


def get_product_details(product_id: str) -> dict | None:
    """Get full details for a specific product by its ID.

    Args:
        product_id: The unique product identifier (e.g., "PROD-001").

    Returns:
        Full product details including inventory count, or None if not found.
    """
    products = _load_products()
    for product in products:
        if product["id"] == product_id:
            return product
    return None


def check_inventory(product_id: str) -> dict:
    """Check current inventory availability for a product.

    Args:
        product_id: The unique product identifier.

    Returns:
        Inventory status with product_id, inventory_count, and in_stock boolean.
    """
    product = get_product_details(product_id)
    if product is None:
        return {"product_id": product_id, "error": "Product not found"}
    return {
        "product_id": product_id,
        "name": product["name"],
        "inventory_count": product["inventory_count"],
        "in_stock": product["inventory_count"] > 0,
    }
