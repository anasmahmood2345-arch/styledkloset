
import json
import re
from html.parser import HTMLParser
from pathlib import Path
from collections import Counter


# --------------------------------------------------
# PATHS
# --------------------------------------------------

PROJECT_ROOT = Path(__file__).resolve().parents[2]

INPUT_FILE = (
    PROJECT_ROOT
    / "product_sync"
    / "data"
    / "gul_ahmed_full_catalogue_v2.json"
)

OUTPUT_FILE = (
    PROJECT_ROOT
    / "product_sync"
    / "data"
    / "gul_ahmed_firestore.json"
)


# --------------------------------------------------
# HTML DESCRIPTION CLEANER
# --------------------------------------------------

class DescriptionParser(HTMLParser):

    def __init__(self):
        super().__init__()
        self.parts = []

    def handle_data(self, data):
        value = data.strip()

        if value:
            self.parts.append(value)


def clean_description(value):

    if not value:
        return ""

    parser = DescriptionParser()
    parser.feed(value)

    return "\n".join(parser.parts)


# --------------------------------------------------
# TEXT EXTRACTION
# --------------------------------------------------

def extract_detail(description, pattern):

    match = re.search(
        pattern,
        description,
        flags=re.IGNORECASE
    )

    if match:
        return match.group(1).strip()

    return ""


def extract_sizes(product):

    sizes = []

    for option in product.get("options", []):

        name = (option.get("name") or "").lower()

        if "size" in name:

            for value in option.get("values", []):
                value = str(value).strip()

                if value and value not in sizes:
                    sizes.append(value)

    return ", ".join(sizes)


def extract_images(product):

    images = sorted(
        product.get("images", []),
        key=lambda image: image.get("position", 9999)
    )

    urls = []

    for image in images:

        url = image.get("src", "")

        if url and url not in urls:
            urls.append(url)

    return urls


def extract_price(product):

    variants = product.get("variants", [])

    available_variants = [
        variant
        for variant in variants
        if variant.get("available")
    ]

    candidates = available_variants or variants

    prices = []

    for variant in candidates:

        try:
            price = float(variant.get("price", 0))

            if price > 0:
                prices.append(price)

        except (TypeError, ValueError):
            continue

    return min(prices) if prices else 0


def extract_fabric(description):

    patterns = [
        r"(?:Shirt|Trouser|Dupatta|Bottom|Top)\s+Fabric\s*:\s*([^\n]+)",
        r"Fabric Type\s*:\s*([^\n]+)",
        r"Material\s*:\s*([^\n]+)",
        r"Composition\s*:\s*([^\n]+)"
    ]

    values = []

    for pattern in patterns:

        value = extract_detail(description, pattern)

        if value:
            value = value.split(".")[0].strip()

            if value not in values:
                values.append(value)

    return ", ".join(values)


# --------------------------------------------------
# GENDER CLASSIFICATION
# --------------------------------------------------

def extract_variant_skus(product):

    skus = []

    for variant in product.get("variants", []):

        sku = (variant.get("sku") or "").strip()

        if sku:
            skus.append(sku.upper())

    return skus


def detect_gender(product, description):

    product_type = (
        product.get("product_type") or ""
    ).strip().lower()

    title = (product.get("title") or "").lower()

    tags_list = product.get("tags", [])

    tags = " ".join(
        str(tag).lower() for tag in tags_list
    )

    handle = (product.get("handle") or "").lower()

    combined = f"{title} {tags} {description.lower()} {handle}"

    # 1. Trust explicit product types first.

    if product_type == "women":
        return "Women"

    if product_type == "men":
        return "Men"

    if product_type == "kids":
        return "Kids"

    if product_type == "women fabric":
        return "Women"

    # 2. Check clear children's clothing indicators.

    kids_patterns = [
        r"\bkids\b",
        r"\bchildren\b",
        r"\bchild\b",
        r"\btoddler\b",
        r"\bjunior girls?\b",
        r"\bjunior boys?\b",
        r"\bgirls?\b",
        r"\bboys?\b"
    ]

    if any(re.search(pattern, combined) for pattern in kids_patterns):
        return "Kids"

    # 3. Check explicit gender-specific tags and descriptions.
    # Word boundaries prevent 'women' from matching 'men'.

    women_patterns = [
        r"\bwomen\b",
        r"\bwoman\b",
        r"\bwomens\b",
        r"\bladies\b",
        r"\bladies'",
        r"\bwm-"
    ]

    men_patterns = [
        r"\bmen\b",
        r"\bmens\b",
        r"\bgents\b",
        r"\bgent\b",
        r"\bmn-"
    ]

    has_women = any(
        re.search(pattern, combined)
        for pattern in women_patterns
    )

    has_men = any(
        re.search(pattern, combined)
        for pattern in men_patterns
    )

    # 4. Check variant SKU prefixes.
    # Gul Ahmed examples:
    # W-BAGS = women's bags
    # W-AP   = women's apparel/footwear
    # M-AP   = men's apparel/footwear

    skus = extract_variant_skus(product)

    sku_gender = set()

    for sku in skus:

        if re.match(r"^W-(?:BAGS|AP)(?:-|$)", sku):
            sku_gender.add("Women")

        elif re.match(r"^M-AP(?:-|$)", sku):
            sku_gender.add("Men")

    # Explicit description/tag evidence takes priority
    # over SKU evidence.

    if has_women and not has_men:
        return "Women"

    if has_men and not has_women:
        return "Men"

    # If the text conflicts, do not guess.

    if has_women and has_men:
        return ""

    # Use SKU only when it gives one clear answer.

    if len(sku_gender) == 1:
        return next(iter(sku_gender))

    return ""


# --------------------------------------------------
# CATEGORY CLASSIFICATION
# --------------------------------------------------

def classify_product(product, description):

    original_type = (
        product.get("product_type") or ""
    ).strip()

    title = (product.get("title") or "").lower()

    tags = " ".join(
        str(tag).lower()
        for tag in product.get("tags", [])
    )

    combined = f"{title} {tags} {description.lower()}"

    # Exclude non-fashion categories.

    if original_type.lower() in [
        "ideas home",
        "fragrances"
    ]:
        return None

    if original_type in [
        "Women",
        "Men",
        "Kids"
    ]:
        return original_type

    if original_type == "Women Fabric":
        return "Women"

    if original_type == "Accessories":
        return "Accessories"

    if original_type == "Slippers":
        return "Footwear"

    if original_type == "Salt":

        gender = detect_gender(product, description)

        return gender if gender else "Clothing"

    if not original_type:

        fashion_words = [
            "bag",
            "handbag",
            "shoulder bag",
            "mini bag",
            "clutch",
            "wallet",
            "clothing",
            "shirt",
            "trouser",
            "dress",
            "suit",
            "jacket",
            "shoes",
            "slipper"
        ]

        if any(word in combined for word in fashion_words):

            if any(word in combined for word in [
                "bag", "clutch", "wallet"
            ]):
                return "Accessories"

            if any(word in combined for word in [
                "slipper", "shoes"
            ]):
                return "Footwear"

            gender = detect_gender(product, description)

            return gender if gender else "Clothing"

    return None


# --------------------------------------------------
# PRODUCT NORMALIZATION
# --------------------------------------------------

def normalize_product(product):

    description = clean_description(
        product.get("body_html", "")
    )

    category = classify_product(
        product,
        description
    )

    if category is None:
        return None

    product_id = product.get("id")

    if product_id is None:
        return None

    title = (
        product.get("title") or "Untitled product"
    ).strip()

    gender = detect_gender(
        product,
        description
    )

    # Extract details from product description.

    color = extract_detail(
        description,
        r"Color\s*:\s*([^\n]+)"
    )

    season = extract_detail(
        description,
        r"Seasonality\s*:\s*([^\n]+)"
    )

    occasion = extract_detail(
        description,
        r"(?:Occasion|Uses/Event)\s*:\s*([^\n]+)"
    )

    fit = extract_detail(
        description,
        r"Fit\s*:\s*([^\n]+)"
    )

    fabric = extract_fabric(description)

    sizes = extract_sizes(product)

    images = extract_images(product)

    if not images:
        return None

    image_url = images[0]

    price = extract_price(product)

    # Extract pattern from product information.

    combined = (
        title + " " + description
    ).lower()

    pattern_words = [
        "embroidered",
        "printed",
        "plain",
        "striped",
        "floral",
        "checked",
        "jacquard",
        "textured"
    ]

    patterns = [
        word.title()
        for word in pattern_words
        if word in combined
    ]

    pattern = ", ".join(patterns)

    # Style classification.

    style = ""

    if category == "Accessories":
        style = "Fashion Accessories"

    elif category == "Footwear":
        style = "Footwear"

    elif (
        product.get("product_type") == "Women Fabric"
        or "unstitched" in combined
    ):
        style = "Unstitched Fabric"

    elif "casual" in combined:
        style = "Casual"

    elif "formal" in combined:
        style = "Formal"

    # Build original product website URL.

    handle = product.get("handle", "")

    product_url = (
        f"https://www.gulahmedshop.com/products/{handle}"
        if handle else ""
    )

    return {

        # Flutter Outfit fields

        "id": f"gul_ahmed_{product_id}",

        "name": title,

        "category": category,

        "image_url": image_url,

        "palette": color,

        "occasion": occasion,

        "brand": "Gul Ahmed",

        "gender": gender,

        "age_group": "Kids" if gender == "Kids" else "",

        "price_pkr": price,

        "sizes": sizes,

        "colors": color,

        "product_url": product_url,

        "fabric": fabric,

        "style": style,

        "season": season,

        "pattern": pattern,

        "fit": fit,

        # Additional useful product information

        "description": description,

        "image_urls": images,

        "tags": product.get("tags", []),

        "source_product_type": product.get("product_type", ""),

        "source_vendor": product.get("vendor", ""),

        "currency": "PKR"

    }


# --------------------------------------------------
# MAIN NORMALIZER
# --------------------------------------------------

def main():

    print("\nGUL AHMED PRODUCT NORMALIZER")
    print("=" * 60)

    if not INPUT_FILE.exists():
        raise FileNotFoundError(
            f"Input catalogue not found: {INPUT_FILE}"
        )

    with open(INPUT_FILE, "r", encoding="utf-8") as file:
        raw_data = json.load(file)

    raw_products = raw_data.get("products", [])

    normalized_products = []

    skipped = 0

    for product in raw_products:

        normalized = normalize_product(product)

        if normalized is None:
            skipped += 1
            continue

        normalized_products.append(normalized)

    # Verify unique IDs.

    ids = [
        product["id"]
        for product in normalized_products
    ]

    if len(ids) != len(set(ids)):
        raise ValueError(
            "Duplicate IDs found in normalized catalogue."
        )

    # Category summary.

    categories = Counter(
        product["category"]
        for product in normalized_products
    )

    gender_counts = Counter(
        product["gender"] or "Not specified"
        for product in normalized_products
    )

    result = {
        "brand": "Gul Ahmed",
        "total_products": len(normalized_products),
        "products": normalized_products
    }

    OUTPUT_FILE.parent.mkdir(
        parents=True,
        exist_ok=True
    )

    temporary_file = OUTPUT_FILE.with_suffix(".tmp")

    with open(
        temporary_file,
        "w",
        encoding="utf-8"
    ) as file:

        json.dump(
            result,
            file,
            ensure_ascii=False,
            indent=2
        )

    # Validate output before replacing final file.

    with open(
        temporary_file,
        "r",
        encoding="utf-8"
    ) as file:

        verified = json.load(file)

    if len(verified["products"]) != len(normalized_products):
        raise ValueError("Output verification failed.")

    temporary_file.replace(OUTPUT_FILE)

    print("\nNORMALIZATION COMPLETED")
    print("=" * 60)

    print("Raw products:", len(raw_products))
    print("Normalized products:", len(normalized_products))
    print("Skipped products:", skipped)
    print("Duplicate IDs:", 0)

    print("\nPRODUCTS BY CATEGORY")

    for category, count in categories.most_common():
        print(f"{category}: {count}")

    print("\nPRODUCTS BY GENDER")

    for gender, count in gender_counts.most_common():
        print(f"{gender}: {count}")

    print("\nOutput file:")
    print(OUTPUT_FILE)


if __name__ == "__main__":
    main()
