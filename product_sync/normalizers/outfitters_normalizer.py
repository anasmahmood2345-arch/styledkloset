
import json
import re
from html.parser import HTMLParser
from pathlib import Path
from collections import Counter


# --------------------------------------------------
# PATHS
# --------------------------------------------------

PROJECT_ROOT = Path(__file__).resolve().parents[2]

INPUT_FILE = PROJECT_ROOT / "outfitters_full_catalogue.json"
OUTPUT_FILE = PROJECT_ROOT / "outfitters_firestore_api.json"


# --------------------------------------------------
# HTML DESCRIPTION CLEANER
# --------------------------------------------------

class DescriptionParser(HTMLParser):

    def __init__(self):
        super().__init__()
        self.parts = []
        self.current = []

    def handle_starttag(self, tag, attrs):
        if tag in ("p", "li", "br", "div"):
            self._flush()

    def handle_endtag(self, tag):
        if tag in ("p", "li", "div"):
            self._flush()

    def handle_data(self, data):
        value = data.strip()
        if value:
            self.current.append(value)

    def _flush(self):
        if self.current:
            self.parts.append(" ".join(self.current))
            self.current = []

    def get_text(self):
        self._flush()
        return "\n".join(self.parts)


def clean_description(html):

    if not html:
        return ""

    parser = DescriptionParser()
    parser.feed(str(html))
    parser.close()

    return parser.get_text()


# --------------------------------------------------
# GENERAL HELPERS
# --------------------------------------------------

def unique_values(values):

    result = []
    seen = set()

    for value in values:
        value = str(value or "").strip()

        if value and value.lower() not in seen:
            result.append(value)
            seen.add(value.lower())

    return result


def get_option_values(options, option_name):

    for option in options or []:

        name = str(option.get("name", "")).strip().lower()

        if name == option_name.lower():
            return unique_values(option.get("values", []))

    return []


def get_tags(product):

    return [
        str(tag).strip()
        for tag in product.get("tags", [])
        if str(tag).strip()
    ]


def find_label(description, labels):

    for label in labels:

        pattern = (
            r"\b"
            + re.escape(label)
            + r"\s*:?\s*([^\n]+)"
        )

        match = re.search(
            pattern,
            description,
            flags=re.IGNORECASE
        )

        if match:
            value = match.group(1).strip(" :-")

            if value:
                return value

    return ""


# --------------------------------------------------
# GENDER NORMALIZATION
# --------------------------------------------------

def normalize_gender(product):

    vendor = str(product.get("vendor") or "").strip().lower()
    tags = " ".join(tag.lower() for tag in get_tags(product))
    title = str(product.get("title") or "").lower()

    combined = f"{vendor} {tags} {title}"

    if vendor in ("men", "man", "mens"):
        return "Men"

    if vendor in ("women", "woman", "womens"):
        return "Women"

    if (
        "toddler" in vendor
        or "boys" in vendor
        or "girls" in vendor
        or "kids" in vendor
    ):
        return "Kids"

    has_kids = bool(re.search(
        r"\b(kids|children|child|toddler|boys|girls|junior)\b",
        combined
    ))

    has_men = bool(re.search(
        r"\b(men|mens|male|gents)\b",
        combined
    ))

    has_women = bool(re.search(
        r"\b(women|womens|woman|ladies)\b",
        combined
    ))

    if has_kids:
        return "Kids"

    if has_men and not has_women:
        return "Men"

    if has_women and not has_men:
        return "Women"

    return ""


# --------------------------------------------------
# CATEGORY NORMALIZATION
# --------------------------------------------------

def normalize_category(product):

    product_type = str(
        product.get("productType") or ""
    ).strip()

    if product_type:
        return product_type.title()

    return "Uncategorized"


# --------------------------------------------------
# FABRIC EXTRACTION
# --------------------------------------------------

def extract_fabric(description):

    values = []

    patterns = [
        r"(?:Shirt|Trouser|Dupatta|Bottom|Top)\s+Fabric\s*:\s*([^\n]+)",
        r"Fabric\s*(?:Type)?\s*:\s*([^\n]+)",
        r"Material\s*:\s*([^\n]+)",
    ]

    for pattern in patterns:

        match = re.search(
            pattern,
            description,
            flags=re.IGNORECASE
        )

        if match and match.group(1).strip():
            values.append(match.group(1).strip())

    composition_pattern = (
        r"\b\d+\s*%\s*"
        r"(cotton|polyester|elastane|polyamide|viscose|"
        r"linen|wool|silk|nylon|rayon|acrylic|modal|"
        r"spandex|denim)\b"
    )

    for match in re.finditer(
        composition_pattern,
        description,
        flags=re.IGNORECASE
    ):
        values.append(match.group(1).title())

    if not values:

        fabric_words = [
            "Cotton", "Linen", "Denim", "Wool", "Silk",
            "Chiffon", "Jersey", "Fleece", "Knit",
            "Leather", "Viscose", "Polyester"
        ]

        for fabric in fabric_words:

            if re.search(
                r"\b" + re.escape(fabric) + r"\b",
                description,
                flags=re.IGNORECASE
            ):
                values.append(fabric)

    return ", ".join(unique_values(values))


# --------------------------------------------------
# FIT EXTRACTION
# --------------------------------------------------

def extract_fit(description, title, tags):

    value = find_label(description, ["Fit"])

    if value:
        return value.split(".")[0].strip()

    combined = " ".join([title] + tags).lower()

    fit_patterns = [
        "straight fit", "regular fit", "slim fit",
        "relaxed fit", "loose fit", "oversized fit",
        "wide leg", "skinny fit", "bootcut",
        "tapered fit", "straight", "regular",
        "oversized", "relaxed", "slim"
    ]

    for pattern in fit_patterns:

        if re.search(
            r"\b" + re.escape(pattern) + r"\b",
            combined
        ):
            return pattern.title()

    return ""


# --------------------------------------------------
# COLOUR EXTRACTION
# --------------------------------------------------

def extract_colors(product):

    options = product.get("options", [])
    colors = get_option_values(options, "Color")

    if colors:
        return colors

    color_names = [
        "Black", "White", "Beige", "Brown", "Navy",
        "Blue", "Green", "Olive", "Grey", "Gray",
        "Red", "Pink", "Purple", "Yellow", "Orange",
        "Cream", "Maroon", "Burgundy", "Teal",
        "Khaki", "Tan", "Off White"
    ]

    found = []

    for tag in get_tags(product):

        for color in color_names:

            if tag.strip().lower() == color.lower():
                found.append(color)

    return unique_values(found)


# --------------------------------------------------
# SEASON EXTRACTION
# --------------------------------------------------

def extract_season(product):

    options = product.get("options", [])
    option_seasons = get_option_values(options, "Season")
    tags = get_tags(product)

    seasons = []

    for tag in tags:

        normalized = tag.strip().lower()

        if normalized in ("summer", "winter", "spring", "autumn"):
            seasons.append(normalized.title())

    for value in option_seasons:

        code = value.upper()

        if code.startswith("SS"):
            seasons.append("Summer")

        elif code.startswith("WS"):
            seasons.append("Winter")

        elif code.startswith("HS"):
            if not seasons:
                seasons.append(value)

        else:
            seasons.append(value)

    return ", ".join(unique_values(seasons))


# --------------------------------------------------
# PATTERN EXTRACTION
# --------------------------------------------------

def extract_pattern(title, tags):

    combined = (title + " " + " ".join(tags)).lower()

    patterns = [
        "embroidered", "embellished", "printed",
        "floral", "striped", "checked", "check",
        "polka dot", "geometric", "jacquard",
        "textured", "plain", "plains", "solid",
        "graphic", "tie dye", "camouflage"
    ]

    found = []

    for pattern in patterns:

        if re.search(
            r"\b" + re.escape(pattern) + r"\b",
            combined
        ):
            found.append(pattern.title())

    return ", ".join(unique_values(found))


# --------------------------------------------------
# STYLE EXTRACTION
# --------------------------------------------------

def extract_style(title, tags, category):

    combined = (
        title + " " + " ".join(tags) + " " + category
    ).lower()

    styles = {
        "Casual": ["casual", "everyday", "daily wear"],
        "Formal": ["formal", "office wear"],
        "Smart Casual": ["smart casual"],
        "Streetwear": ["streetwear", "oversized"],
        "Sporty": ["sport", "sportswear", "activewear"],
        "Classic": ["classic", "timeless", "basics"],
        "Traditional": ["traditional"],
        "Minimal": ["minimal", "minimalist"],
    }

    found = []

    for style, keywords in styles.items():

        if any(keyword in combined for keyword in keywords):
            found.append(style)

    if not found and category.lower() in (
        "jeans", "tees", "t-shirts", "shorts",
        "trousers", "shirts"
    ):
        found.append("Casual")

    return ", ".join(unique_values(found))


# --------------------------------------------------
# OCCASION EXTRACTION
# --------------------------------------------------

def extract_occasion(title, description, tags):

    combined = (
        title + " " + description + " " + " ".join(tags)
    ).lower()

    occasion_keywords = {
        "University": ["university", "campus", "college"],
        "Work": ["workwear", "office wear", "work outfit"],
        "Formal events": ["formal", "business formal"],
        "Wedding / festive": [
            "wedding", "festive", "eid", "celebration"
        ],
        "Travel": ["travel", "airport"],
        "Workout": ["workout", "gym", "activewear"],
        "Outdoor": ["outdoor", "hiking"],
        "Everyday": ["everyday", "daily wear", "casual wear"],
    }

    found = []

    for occasion, keywords in occasion_keywords.items():

        if any(keyword in combined for keyword in keywords):
            found.append(occasion)

    return ", ".join(unique_values(found))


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

        if amount is None:
            continue

        try:
            prices.append(float(amount))
        except (ValueError, TypeError):
            continue

    return min(prices) if prices else None


# --------------------------------------------------
# VARIANT CONVERSION
# --------------------------------------------------

def convert_variants(variants):

    converted = []

    for variant in variants:

        price = variant.get("price") or {}
        compare_price = variant.get("compareAtPrice") or {}

        try:
            price_amount = (
                float(price["amount"])
                if price.get("amount") is not None
                else None
            )
        except (ValueError, TypeError):
            price_amount = None

        try:
            compare_amount = (
                float(compare_price["amount"])
                if compare_price.get("amount") is not None
                else None
            )
        except (ValueError, TypeError):
            compare_amount = None

        converted.append({
            "id": variant.get("id"),
            "title": variant.get("title"),
            "sku": variant.get("sku"),
            "available": variant.get("availableForSale", False),
            "price_pkr": price_amount,
            "currency": price.get("currencyCode"),
            "compare_at_price_pkr": compare_amount,
            "selected_options": variant.get("selectedOptions", []),
        })

    return converted


# --------------------------------------------------
# PRODUCT NORMALIZATION
# --------------------------------------------------

def normalize_product(product):

    title = str(
        product.get("title") or "Untitled product"
    ).strip()

    description = clean_description(
        product.get("descriptionHtml", "")
    )

    tags = get_tags(product)
    options = product.get("options", [])
    variants = product.get("variants", [])
    images = product.get("images", [])

    shopify_id = product.get("id", "")
    firestore_id = product.get("firestore_id")

    if not firestore_id:
        firestore_id = (
            "outfitters_" + str(shopify_id).split("/")[-1]
        )

    image_urls = [
        image.get("url")
        for image in images
        if image.get("url")
    ]

    featured_image = product.get("featuredImage") or {}

    main_image = (
        featured_image.get("url")
        or (image_urls[0] if image_urls else None)
    )

    colors = extract_colors(product)
    sizes = get_option_values(options, "Size")

    available_sizes = set()
    available_colors = set()

    for variant in variants:

        if not variant.get("availableForSale"):
            continue

        for selected in variant.get("selectedOptions", []):

            option_name = str(
                selected.get("name", "")
            ).lower()

            option_value = selected.get("value")

            if option_name == "size" and option_value:
                available_sizes.add(option_value)

            elif option_name == "color" and option_value:
                available_colors.add(option_value)

    gender = normalize_gender(product)
    category = normalize_category(product)

    fabric = extract_fabric(description)
    fit = extract_fit(description, title, tags)
    season = extract_season(product)
    pattern = extract_pattern(title, tags)
    style = extract_style(title, tags, category)
    occasion = extract_occasion(title, description, tags)

    product_url = product.get("product_url")

    if not product_url and product.get("handle"):
        product_url = (
            "https://outfitters.com.pk/products/"
            + product["handle"]
        )

    return {

        "id": firestore_id,
        "brand": "Outfitters",
        "name": title,
        "category": category,
        "gender": gender,
        "age_group": "Kids" if gender == "Kids" else "",

        "price_pkr": get_product_price(variants),
        "compare_at_price_pkr": get_compare_at_price(variants),

        "colors": colors,
        "sizes": sizes,

        "image_url": main_image,
        "product_url": product_url,

        "fabric": fabric,
        "style": style,
        "season": season,
        "pattern": pattern,
        "fit": fit,
        "occasion": occasion,

        "description": description,
        "description_html": product.get("descriptionHtml", ""),
        "tags": tags,

        "shopify_id": shopify_id,
        "handle": product.get("handle"),
        "audience": product.get("vendor"),

        "images": images,
        "image_urls": image_urls,

        "variants": convert_variants(variants),

        "available_sizes": sorted(available_sizes),
        "available_colors": sorted(available_colors),

        "available_for_sale": any(
            variant.get("availableForSale", False)
            for variant in variants
        ),

        "options": options,
        "currency": "PKR",
    }


# --------------------------------------------------
# MAIN NORMALIZER
# --------------------------------------------------

def main():

    print("\nOUTFITTERS PRODUCT NORMALIZER")
    print("=" * 60)

    if not INPUT_FILE.exists():
        raise FileNotFoundError(
            f"Input catalogue not found: {INPUT_FILE}"
        )

    with open(INPUT_FILE, "r", encoding="utf-8") as file:
        raw_data = json.load(file)

    if not isinstance(raw_data, list):
        raise ValueError(
            "Expected the Outfitters catalogue to be a JSON list."
        )

    normalized_products = [
        normalize_product(product)
        for product in raw_data
    ]

    ids = [
        product["id"]
        for product in normalized_products
    ]

    duplicate_count = len(ids) - len(set(ids))

    if duplicate_count:
        raise ValueError(
            f"Duplicate product IDs found: {duplicate_count}"
        )

    gender_counts = Counter(
        product["gender"] or "Not specified"
        for product in normalized_products
    )

    category_counts = Counter(
        product["category"]
        for product in normalized_products
    )

    attribute_counts = {
        "Fabric": sum(bool(p["fabric"]) for p in normalized_products),
        "Fit": sum(bool(p["fit"]) for p in normalized_products),
        "Season": sum(bool(p["season"]) for p in normalized_products),
        "Pattern": sum(bool(p["pattern"]) for p in normalized_products),
        "Style": sum(bool(p["style"]) for p in normalized_products),
        "Occasion": sum(bool(p["occasion"]) for p in normalized_products),
    }

    missing_images = sum(
        not product["image_url"]
        for product in normalized_products
    )

    missing_prices = sum(
        product["price_pkr"] is None
        for product in normalized_products
    )

    temporary_file = OUTPUT_FILE.with_suffix(".tmp")

    with open(temporary_file, "w", encoding="utf-8") as file:
        json.dump(
            normalized_products,
            file,
            indent=2,
            ensure_ascii=False
        )

    with open(temporary_file, "r", encoding="utf-8") as file:
        verified = json.load(file)

    if len(verified) != len(normalized_products):
        raise ValueError("Output verification failed.")

    temporary_file.replace(OUTPUT_FILE)

    print("\nNORMALIZATION COMPLETED")
    print("=" * 60)

    print("Raw products:", len(raw_data))
    print("Normalized products:", len(normalized_products))
    print("Duplicate IDs:", duplicate_count)
    print("Missing images:", missing_images)
    print("Missing prices:", missing_prices)

    print("\nPRODUCTS BY GENDER")

    for gender, count in gender_counts.most_common():
        print(f"{gender}: {count}")

    print("\nPRODUCTS BY CATEGORY")

    for category, count in category_counts.most_common():
        print(f"{category}: {count}")

    print("\nATTRIBUTE COVERAGE")

    for attribute, count in attribute_counts.items():

        percentage = (
            count / len(normalized_products) * 100
            if normalized_products else 0
        )

        print(
            f"{attribute}: {count} / "
            f"{len(normalized_products)} ({percentage:.1f}%)"
        )

    print("\nOutput file:")
    print(OUTPUT_FILE)


if __name__ == "__main__":
    main()
