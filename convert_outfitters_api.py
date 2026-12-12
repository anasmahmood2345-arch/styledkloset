
import json
import re
from html.parser import HTMLParser
from pathlib import Path
from collections import Counter


INPUT_FILE = "outfitters_full_catalogue.json"
OUTPUT_FILE = "outfitters_firestore_api.json"


# --------------------------------------------------
# HTML DESCRIPTION CLEANER
# --------------------------------------------------

class HTMLTextExtractor(HTMLParser):

    def __init__(self):
        super().__init__()
        self.parts = []

    def handle_data(self, data):
        cleaned = data.strip()

        if cleaned:
            self.parts.append(cleaned)


def clean_description(html):

    if not html:
        return ""

    parser = HTMLTextExtractor()
    parser.feed(html)

    return " ".join(parser.parts)


# --------------------------------------------------
# GENDER NORMALIZATION
# --------------------------------------------------

def normalize_gender(audience):

    audience = (audience or "").strip().lower()

    if audience == "men":
        return "Men"

    if audience == "women":
        return "Women"

    if audience.startswith("boys") or audience.startswith("girls"):
        return "Kids"

    return "Other"


# --------------------------------------------------
# OPTION EXTRACTION
# --------------------------------------------------

def get_option_values(options, option_name):

    for option in options:

        if option.get("name", "").strip().lower() == option_name.lower():

            return option.get("values", [])

    return []


# --------------------------------------------------
# PRICE EXTRACTION
# --------------------------------------------------

def get_product_price(variants):

    available_prices = []
    all_prices = []

    for variant in variants:

        price = variant.get("price") or {}

        amount = price.get("amount")

        if amount is None:
            continue

        try:
            amount = float(amount)
        except (ValueError, TypeError):
            continue

        all_prices.append(amount)

        if variant.get("availableForSale"):
            available_prices.append(amount)

    if available_prices:
        return min(available_prices)

    if all_prices:
        return min(all_prices)

    return None


def get_compare_at_price(variants):

    prices = []

    for variant in variants:

        compare_price = variant.get("compareAtPrice") or {}

        amount = compare_price.get("amount")

        if amount is not None:

            try:
                prices.append(float(amount))
            except (ValueError, TypeError):
                pass

    return min(prices) if prices else None


# --------------------------------------------------
# VARIANT CONVERSION
# --------------------------------------------------

def convert_variants(variants):

    converted = []

    for variant in variants:

        price = variant.get("price") or {}
        compare_price = variant.get("compareAtPrice") or {}

        converted.append({

            "id": variant.get("id"),

            "title": variant.get("title"),

            "sku": variant.get("sku"),

            "available": variant.get("availableForSale", False),

            "price_pkr": (
                float(price["amount"])
                if price.get("amount") is not None
                else None
            ),

            "currency": price.get("currencyCode"),

            "compare_at_price_pkr": (
                float(compare_price["amount"])
                if compare_price.get("amount") is not None
                else None
            ),

            "selected_options": variant.get(
                "selectedOptions", []
            )

        })

    return converted


# --------------------------------------------------
# PRODUCT CONVERSION
# --------------------------------------------------

def convert_product(product):

    shopify_id = product.get("id", "")

    firestore_id = product.get("firestore_id")

    if not firestore_id:
        firestore_id = "outfitters_" + shopify_id.split("/")[-1]

    options = product.get("options", [])

    variants = product.get("variants", [])

    images = product.get("images", [])

    image_urls = [
        image["url"]
        for image in images
        if image.get("url")
    ]

    featured_image = product.get("featuredImage") or {}

    main_image = (
        featured_image.get("url")
        or (image_urls[0] if image_urls else None)
    )

    colors = get_option_values(options, "Color")

    sizes = get_option_values(options, "Size")

    seasons = get_option_values(options, "Season")

    available_sizes = set()
    available_colors = set()

    for variant in variants:

        if not variant.get("availableForSale"):
            continue

        for selected in variant.get("selectedOptions", []):

            option_name = selected.get("name", "").lower()

            option_value = selected.get("value")

            if option_name == "size" and option_value:
                available_sizes.add(option_value)

            elif option_name == "color" and option_value:
                available_colors.add(option_value)

    converted_variants = convert_variants(variants)

    product_url = product.get("product_url")

    if not product_url and product.get("handle"):
        product_url = (
            "https://outfitters.com.pk/products/"
            + product["handle"]
        )

    return {

        # Existing StyledKloset fields

        "id": firestore_id,

        "brand": "Outfitters",

        "name": product.get("title", ""),

        "category": product.get("productType") or "Uncategorized",

        "gender": normalize_gender(product.get("vendor")),

        "price_pkr": get_product_price(variants),

        "colors": colors,

        "sizes": sizes,

        "image_url": main_image,

        "product_url": product_url,


        # Additional product information

        "shopify_id": shopify_id,

        "handle": product.get("handle"),

        "audience": product.get("vendor"),

        "description": clean_description(
            product.get("descriptionHtml")
        ),

        "description_html": product.get("descriptionHtml"),

        "tags": product.get("tags", []),

        "season": seasons,

        "images": images,

        "image_urls": image_urls,

        "variants": converted_variants,

        "available_sizes": sorted(available_sizes),

        "available_colors": sorted(available_colors),

        "available_for_sale": any(
            variant.get("availableForSale", False)
            for variant in variants
        ),

        "compare_at_price_pkr": get_compare_at_price(variants),

        "options": options,

        "currency": "PKR"

    }


# --------------------------------------------------
# MAIN CONVERSION
# --------------------------------------------------

def main():

    input_path = Path(INPUT_FILE)

    if not input_path.exists():
        print("ERROR: Input catalogue file not found.")
        return

    with open(input_path, "r", encoding="utf-8") as file:
        products = json.load(file)

    print("Starting Outfitters API conversion...")
    print("Original products:", len(products))

    converted_products = [
        convert_product(product)
        for product in products
    ]

    # Check duplicate Firestore IDs
    ids = [
        product["id"]
        for product in converted_products
    ]

    duplicate_count = len(ids) - len(set(ids))

    # Statistics
    gender_counts = Counter(
        product["gender"]
        for product in converted_products
    )

    missing_images = sum(
        1 for product in converted_products
        if not product["image_url"]
    )

    missing_prices = sum(
        1 for product in converted_products
        if product["price_pkr"] is None
    )

    with open(
        OUTPUT_FILE,
        "w",
        encoding="utf-8"
    ) as file:

        json.dump(
            converted_products,
            file,
            indent=2,
            ensure_ascii=False
        )

    print("\n================================")
    print("CONVERSION SUCCESSFUL")
    print("================================")

    print("Original products:", len(products))
    print("Converted products:", len(converted_products))

    print("\nProducts by gender:")

    for gender, count in gender_counts.items():
        print(f"{gender}: {count}")

    print("\nDATA VALIDATION")

    print("Duplicate IDs:", duplicate_count)
    print("Products without images:", missing_images)
    print("Products without prices:", missing_prices)

    print("\nOutput file:", Path(OUTPUT_FILE).resolve())


if __name__ == "__main__":
    main()
