
import json
import re
import html
from pathlib import Path


PROJECT_ROOT = Path(__file__).resolve().parents[2]

INPUT_FILE = PROJECT_ROOT / "nishat_full_catalogue.json"
OUTPUT_FILE = PROJECT_ROOT / "product_sync" / "data" / "nishat_firestore.json"

BASE_URL = "https://nishatlinen.com"


def clean_list(values):
    result = []
    seen = set()

    for value in values:
        value = str(value).strip()

        if value and value.lower() not in seen:
            result.append(value)
            seen.add(value.lower())

    return result


def contains_word(text, words):
    return any(
        re.search(r"\b" + re.escape(word) + r"\b", text, re.IGNORECASE)
        for word in words
    )


def clean_description(raw_html):
    text = re.sub(r"<[^>]+>", " ", raw_html or "")
    text = html.unescape(text)
    text = re.sub(r"\s+", " ", text)
    return text.strip()


def get_option_values(product, option_names):
    values = []

    for option in product.get("options", []):
        name = option.get("name", "").strip().lower()

        if name in option_names:
            values.extend(option.get("values", []))

    return clean_list(values)


def get_gender(product):
    tags = " ".join(product.get("tags", [])).lower()

    men_words = ["men", "mens", "male", "gents"]
    women_words = ["women", "womens", "female", "ladies"]
    kids_words = ["boys", "girls", "kids", "children"]

    # First priority: explicit gender tags.
    men_tag = contains_word(tags, men_words)
    women_tag = contains_word(tags, women_words)
    kids_tag = contains_word(tags, kids_words)

    explicit_matches = sum([men_tag, women_tag, kids_tag])

    if explicit_matches == 1:
        if men_tag:
            return "Men"
        if women_tag:
            return "Women"
        if kids_tag:
            return "Kids"

    if explicit_matches > 1:
        return ""

    # Second priority: clear gender indicators in the description.
    description = clean_description(
        product.get("body_html", "")
    ).lower()

    if contains_word(description, men_words):
        return "Men"

    if contains_word(description, women_words):
        return "Women"

    if contains_word(description, kids_words):
        return "Kids"

    # Strong women's garment indicators.
    women_garments = [
        "dupatta",
        "lehenga",
        "abaya",
        "saree",
        "sharara",
        "feminine",
    ]

    if contains_word(description, women_garments):
        return "Women"

    return ""



def extract_description_values(description, label):
    """
    Extract Fabric and Color values from product descriptions.
    For colours, remove garment-component descriptions.
    """

    stop_labels = (
        r"Fabric|Color|Colour|Note|Disclaimer|"
        r"Care Instructions|Product Detail|Description|Size"
    )

    pattern = (
        rf"\b{label}\s*:\s*(.*?)"
        rf"(?=\s+(?:{stop_labels})\s*:|$)"
    )

    matches = re.findall(
        pattern,
        description,
        flags=re.IGNORECASE
    )

    values = []

    component_words = [
        "dupatta",
        "shawl",
        "trousers",
        "trouser",
        "shalwar",
        "shirt",
        "dress",
        "kurta",
        "jacket",
        "inner",
        "skirt",
        "waistcoat",
        "coat",
    ]

    for match in matches:
        value = match.strip(" .,:;-\t")

        if label.lower() in ("color", "colour", r"colou?r"):
            # Stop before garment component descriptions.
            component_pattern = (
                r"\b(?:"
                + "|".join(component_words)
                + r")\b"
            )

            component_match = re.search(
                component_pattern,
                value,
                flags=re.IGNORECASE
            )

            if component_match:
                value = value[:component_match.start()].strip()

        if value:
            values.append(value)

    return clean_list(values)

def get_description_attributes(product):
    description = clean_description(
        product.get("body_html", "")
    )

    fabrics = extract_description_values(
        description, "Fabric"
    )

    colors = extract_description_values(
        description, r"Colou?r"
    )

    return {
        "fabric": ", ".join(fabrics),
        "colors": colors,
        "description": description,
    }


def get_season(product):
    text = " ".join(product.get("tags", [])).lower()

    if "winter" in text:
        return "Winter"

    if "summer" in text:
        return "Summer"

    return ""


def get_pattern(product):
    text = " ".join(
        product.get("tags", [])
    ).lower()

    text += " " + product.get("title", "").lower()

    for pattern in [
        "embroidered",
        "printed",
        "plain",
        "dyed",
        "floral",
    ]:
        if pattern in text:
            return pattern.title()

    return ""


def normalize_product(product):
    product_id = str(product.get("id", "")).strip()

    if not product_id:
        return None

    variants = product.get("variants", [])
    images = product.get("images", [])

    prices = [
        float(v["price"])
        for v in variants
        if v.get("price") not in (None, "")
    ]

    available_sizes = get_option_values(
        product, {"size", "sizing"}
    )

    option_colors = get_option_values(
        product, {"color", "colour"}
    )

    image_urls = [
        image.get("src")
        for image in images
        if image.get("src")
    ]

    main_image = image_urls[0] if image_urls else ""

    handle = product.get("handle", "")
    product_url = (
        f"{BASE_URL}/products/{handle}"
        if handle else ""
    )

    attributes = get_description_attributes(product)

    # Combine option colours and description colours.
    all_colors = clean_list(
        option_colors + attributes["colors"]
    )

    compare_prices = [
        float(v["compare_at_price"])
        for v in variants
        if v.get("compare_at_price") not in (None, "")
    ]

    return {
        # Existing Flutter Outfit model fields
        "id": f"nishat_{product_id}",
        "brand": "Nishat Linen",
        "name": product.get("title", "Untitled product"),
        "category": product.get("product_type", ""),
        "gender": get_gender(product),
        "age_group": "",
        "price_pkr": min(prices) if prices else 0,
        "colors": ", ".join(all_colors),
        "sizes": ", ".join(available_sizes),
        "image_url": main_image,
        "product_url": product_url,
        "occasion": "",
        "fabric": attributes["fabric"],
        "style": "",
        "season": get_season(product),
        "pattern": get_pattern(product),
        "fit": "",

        # Additional catalogue information
        "subtitle": "Nishat Linen",
        "handle": handle,
        "shopify_id": product_id,
        "source_vendor": product.get("vendor", ""),
        "description": attributes["description"],
        "description_html": product.get("body_html", ""),
        "tags": product.get("tags", []),
        "images": images,
        "image_urls": image_urls,
        "variants": variants,
        "available_sizes": available_sizes,
        "available_colors": all_colors,
        "available_for_sale": any(
            v.get("available", False)
            for v in variants
        ),
        "compare_at_price_pkr": max(
            compare_prices,
            default=0
        ),
        "options": product.get("options", []),
        "currency": "PKR",
        "price_source_currency": None,
    }


def main():
    if not INPUT_FILE.exists():
        raise FileNotFoundError(INPUT_FILE)

    with open(INPUT_FILE, "r", encoding="utf-8") as file:
        products = json.load(file)

    converted = []
    seen_ids = set()

    duplicate_count = 0
    missing_id_count = 0

    for product in products:
        normalized = normalize_product(product)

        if normalized is None:
            missing_id_count += 1
            continue

        if normalized["id"] in seen_ids:
            duplicate_count += 1
            continue

        seen_ids.add(normalized["id"])
        converted.append(normalized)

    OUTPUT_FILE.parent.mkdir(
        parents=True,
        exist_ok=True
    )

    with open(OUTPUT_FILE, "w", encoding="utf-8") as file:
        json.dump(
            converted,
            file,
            ensure_ascii=False,
            indent=2
        )

    print("\nNISHAT LINEN CONVERSION COMPLETED")
    print("=" * 50)

    print("Original products:", len(products))
    print("Converted products:", len(converted))
    print("Duplicate IDs:", duplicate_count)
    print("Missing IDs:", missing_id_count)

    print("\nGENDER DISTRIBUTION")

    genders = {}

    for product in converted:
        gender = product["gender"] or "Unclassified"
        genders[gender] = genders.get(gender, 0) + 1

    for gender, count in sorted(genders.items()):
        print(f"{gender}: {count}")

    print("\nDATA QUALITY")

    print(
        "Products with images:",
        sum(bool(p["image_url"]) for p in converted)
    )

    print(
        "Products with prices:",
        sum(p["price_pkr"] > 0 for p in converted)
    )

    print(
        "Products with sizes:",
        sum(bool(p["sizes"]) for p in converted)
    )

    print(
        "Products with colours:",
        sum(bool(p["colors"]) for p in converted)
    )

    print(
        "Products with fabric:",
        sum(bool(p["fabric"]) for p in converted)
    )

    print("\nOUTPUT:", OUTPUT_FILE)


if __name__ == "__main__":
    main()
