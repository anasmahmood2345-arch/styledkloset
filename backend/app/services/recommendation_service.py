
import json
from pathlib import Path
from functools import lru_cache


PROJECT_ROOT = Path(__file__).resolve().parents[3]

DATASET_PATH = (
    PROJECT_ROOT
    / "ai_recommendation"
    / "data"
    / "products_unified.json"
)


def clean_list(value):
    """Convert product attributes into comparable lowercase lists."""

    if value is None or value == "":
        return []

    if isinstance(value, list):
        return [
            str(item).strip().lower()
            for item in value
            if item is not None and str(item).strip()
        ]

    if isinstance(value, str):
        return [
            item.strip().lower()
            for item in value.split(",")
            if item.strip()
        ]

    return [str(value).strip().lower()]


@lru_cache(maxsize=1)
def load_products():
    """Load the unified product catalogue once and cache it."""

    if not DATASET_PATH.exists():
        raise FileNotFoundError(
            f"Recommendation dataset not found: {DATASET_PATH}"
        )

    with DATASET_PATH.open("r", encoding="utf-8") as file:
        dataset = json.load(file)

    products = dataset.get("products", [])

    if not isinstance(products, list):
        raise ValueError("Invalid unified product dataset.")

    return products


def get_dataset_summary():
    """Return basic information about the loaded catalogue."""

    products = load_products()

    brand_counts = {}

    for product in products:
        brand = product.get("brand", "Unknown")
        brand_counts[brand] = brand_counts.get(brand, 0) + 1

    return {
        "total_products": len(products),
        "brand_counts": brand_counts,
    }


def prepare_product_features(product):
    """Prepare comparable attributes without inventing missing values."""

    return {
        "id": product.get("id"),
        "name": product.get("name"),
        "brand": product.get("brand"),
        "category": product.get("category"),
        "gender": product.get("gender"),
        "age_group": product.get("age_group"),
        "price_pkr": product.get("price_pkr"),
        "colors": clean_list(product.get("normalized_colors")),
        "sizes": clean_list(product.get("normalized_sizes")),
        "fabric": clean_list(product.get("fabric")),
        "style": clean_list(product.get("style")),
        "season": clean_list(product.get("season")),
        "pattern": clean_list(product.get("pattern")),
        "fit": clean_list(product.get("fit")),
        "occasion": clean_list(product.get("occasion")),
        "image_url": product.get("image_url"),
        "product_url": product.get("product_url"),
    }
