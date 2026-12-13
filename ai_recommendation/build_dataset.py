
import json
from pathlib import Path
from collections import Counter

PROJECT_ROOT = Path(__file__).resolve().parent.parent

SOURCES = {
    "Outfitters": PROJECT_ROOT / "outfitters_firestore_api.json",
    "Nishat Linen": PROJECT_ROOT / "product_sync" / "data" / "nishat_firestore.json",
    "Gul Ahmed": PROJECT_ROOT / "product_sync" / "data" / "gul_ahmed_firestore.json",
}

OUTPUT_DIR = PROJECT_ROOT / "ai_recommendation" / "data"
OUTPUT_FILE = OUTPUT_DIR / "products_unified.json"

CHECK_FIELDS = [
    "image_url", "price_pkr", "colors", "sizes",
    "fabric", "style", "season", "pattern",
    "fit", "occasion", "gender"
]


def to_list(value):
    """Convert list or comma-separated string into a clean list."""

    if value is None or value == "":
        return []

    if isinstance(value, list):
        return [
            str(item).strip()
            for item in value
            if item is not None and str(item).strip()
        ]

    if isinstance(value, str):
        return [
            item.strip()
            for item in value.split(",")
            if item.strip()
        ]

    return [str(value).strip()]


def is_missing(value):
    return value is None or value == "" or value == []


def load_products(brand, file_path):
    print(f"\nReading {brand}...")

    with file_path.open("r", encoding="utf-8") as file:
        data = json.load(file)

    if isinstance(data, dict):
        products = data.get("products")

        if not isinstance(products, list):
            raise ValueError(f"Invalid products structure in {file_path}")
    elif isinstance(data, list):
        products = data
    else:
        raise ValueError(f"Unsupported JSON structure: {file_path}")

    print(f"Loaded: {len(products)} products")

    return products


def main():
    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)

    unified_products = []
    seen_ids = set()

    brand_counts = {}
    missing_counts = Counter()
    quality_counts = Counter()

    for brand, file_path in SOURCES.items():

        if not file_path.exists():
            raise FileNotFoundError(f"Missing source file: {file_path}")

        products = load_products(brand, file_path)

        brand_counts[brand] = len(products)

        for original in products:

            if not isinstance(original, dict):
                raise ValueError(f"Invalid product record in {brand}")

            product = dict(original)

            product_id = str(product.get("id", "")).strip()

            if not product_id:
                raise ValueError(
                    f"Product without ID found in {brand}"
                )

            if product_id in seen_ids:
                raise ValueError(
                    f"Duplicate product ID found: {product_id}"
                )

            seen_ids.add(product_id)

            # Keep original source fields unchanged.
            # Add standardized fields for the recommendation engine.
            product["normalized_colors"] = to_list(
                product.get("colors") or product.get("palette")
            )

            product["normalized_sizes"] = to_list(
                product.get("sizes")
            )

            product["source_brand"] = brand

            flags = []

            for field in CHECK_FIELDS:
                if is_missing(product.get(field)):
                    missing_counts[f"{brand}:{field}"] += 1
                    flags.append(f"missing_{field}")

            # Validate price without removing the product.
            try:
                price = float(product.get("price_pkr"))

                if price <= 1:
                    flags.append("price_requires_review")
                    quality_counts[f"{brand}:price_review"] += 1

                if price <= 0:
                    flags.append("invalid_price")
                    quality_counts[f"{brand}:invalid_price"] += 1

            except (TypeError, ValueError):
                flags.append("invalid_price")
                quality_counts[f"{brand}:invalid_price"] += 1

            product["data_quality_flags"] = flags

            unified_products.append(product)

    # Final integrity checks.
    total = len(unified_products)

    if total != len(seen_ids):
        raise ValueError("Product ID integrity check failed.")

    result = {
        "dataset_name": "StyledKloset Unified Fashion Catalogue",
        "version": "1.0",
        "total_products": total,
        "brand_counts": brand_counts,
        "products": unified_products,
    }

    with OUTPUT_FILE.open("w", encoding="utf-8") as file:
        json.dump(
            result,
            file,
            ensure_ascii=False,
            indent=2,
            allow_nan=False
        )

    print("\n" + "=" * 60)
    print("UNIFIED DATASET CREATED SUCCESSFULLY")
    print("=" * 60)

    print("Total products:", total)
    print("Unique product IDs:", len(seen_ids))
    print("Duplicate IDs: 0")

    print("\nBRAND COUNTS:")
    for brand, count in brand_counts.items():
        print(f"{brand}: {count}")

    print("\nPRICE REVIEW FLAGS:")
    for key, count in quality_counts.items():
        print(f"{key}: {count}")

    print("\nOUTPUT FILE:")
    print(OUTPUT_FILE)


if __name__ == "__main__":
    main()
