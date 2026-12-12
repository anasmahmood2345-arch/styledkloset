
import json
import re
import html
from pathlib import Path

INPUT_FILE = Path("outfitters_products.json")
OUTPUT_FILE = Path("outfitters_firestore.json")


def clean_html(value):
    """Remove HTML tags from product descriptions."""
    if not value:
        return ""

    value = re.sub(r"<[^>]+>", " ", value)
    value = html.unescape(value)
    return " ".join(value.split())


def get_option_values(product, option_name):
    """Extract values from Shopify product options."""
    for option in product.get("options", []):
        if option.get("name", "").lower() == option_name.lower():
            return option.get("values", [])

    return []


def get_gender(vendor):
    """Convert Outfitters audience labels into app-friendly values."""
    vendor = (vendor or "").lower()

    if "women" in vendor or "girl" in vendor:
        return "Kids" if "junior" in vendor else "Women"

    if "men" in vendor or "boy" in vendor:
        return "Kids" if "junior" in vendor else "Men"

    return "Unisex"


def convert_product(product):
    variants = product.get("variants", [])
    tags = product.get("tags", [])

    available_variants = [
        variant for variant in variants
        if variant.get("available") is True
    ]

    # Use the lowest available variant price.
    # If none are available, retain the lowest listed price.
    priced_variants = [
        variant for variant in (available_variants or variants)
        if variant.get("price") is not None
    ]

    prices = [
        float(variant["price"])
        for variant in priced_variants
    ]

    price = min(prices) if prices else 0

    # Collect colours and sizes from product options.
    colors = get_option_values(product, "Color")
    sizes = get_option_values(product, "Size")
    seasons = get_option_values(product, "Season")

    # Fallback to variant options if product options are missing.
    if not colors:
        colors = sorted({
            variant.get("option1")
            for variant in variants
            if variant.get("option1")
        })

    if not sizes:
        sizes = sorted({
            variant.get("option2")
            for variant in variants
            if variant.get("option2")
        })

    images = [
        image.get("src")
        for image in product.get("images", [])
        if image.get("src")
    ]

    # Include variant images that may not appear in the main image list.
    for variant in variants:
        featured = variant.get("featured_image") or {}
        image_url = featured.get("src")

        if image_url and image_url not in images:
            images.append(image_url)

    handle = product.get("handle", "")
    product_url = (
        f"https://outfitters.com.pk/products/{handle}"
        if handle else ""
    )

    audience = product.get("vendor", "")
    product_type = product.get("product_type", "")

    return {
        "id": f"outfitters_{product.get('id')}",
        "source_id": str(product.get("id", "")),
        "brand": "Outfitters",
        "name": product.get("title", ""),
        "category": product_type,
        "gender": get_gender(audience),
        "audience": audience,
        "price_pkr": price,
        "colors": colors,
        "sizes": sizes,
        "season": seasons,
        "tags": tags,
        "description": clean_html(product.get("body_html", "")),
        "image_url": images[0] if images else "",
        "all_images": images,
        "product_url": product_url,
        "available": len(available_variants) > 0,
        "variants": [
            {
                "id": str(variant.get("id", "")),
                "title": variant.get("title", ""),
                "sku": variant.get("sku", ""),
                "price": float(variant["price"])
                    if variant.get("price") else None,
                "compare_at_price": float(variant["compare_at_price"])
                    if variant.get("compare_at_price") else None,
                "available": variant.get("available", False),
                "color": variant.get("option1"),
                "size": variant.get("option2"),
                "season": variant.get("option3"),
            }
            for variant in variants
        ]
    }


def main():
    if not INPUT_FILE.exists():
        print("ERROR: outfitters_products.json was not found.")
        print("Place it in the same folder as this Python file.")
        return

    try:
        with INPUT_FILE.open("r", encoding="utf-8") as file:
            data = json.load(file)

        products = data.get("products", [])

        if not products:
            print("No products found. Check the saved JSON file.")
            return

        converted = [
            convert_product(product)
            for product in products
        ]

        with OUTPUT_FILE.open("w", encoding="utf-8") as file:
            json.dump(converted, file, indent=2, ensure_ascii=False)

        print("\nCONVERSION SUCCESSFUL")
        print("-------------------------")
        print("Original products:", len(products))
        print("Converted products:", len(converted))

        genders = {}
        for product in converted:
            gender = product["gender"]
            genders[gender] = genders.get(gender, 0) + 1

        print("\nProducts by audience:")
        for gender, count in genders.items():
            print(f"{gender}: {count}")

        print("\nOutput file:", OUTPUT_FILE.resolve())
        print("Existing Firebase data was not changed.")

    except json.JSONDecodeError:
        print("ERROR: The saved file is not valid JSON.")
        print("Open it in a text editor and check its contents.")

    except Exception as error:
        print("Conversion error:", error)


if __name__ == "__main__":
    main()
