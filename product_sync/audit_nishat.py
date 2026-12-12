
import json
import re
from collections import Counter
from pathlib import Path

path = Path(__file__).parent / "data" / "nishat_firestore.json"

with open(path, encoding="utf-8") as f:
    products = json.load(f)

print("TOTAL PRODUCTS:", len(products))

print("\nGENDER DISTRIBUTION:")
print(Counter(p["gender"] for p in products))

print("\nCATEGORY DISTRIBUTION:")
print(Counter(p["category"] for p in products).most_common(20))

print("\nOPTION NAMES FOUND IN ORIGINAL DATA:")

original_path = Path(__file__).parents[1] / "nishat_full_catalogue.json"

with open(original_path, encoding="utf-8") as f:
    original = json.load(f)

option_names = Counter(
    option.get("name", "")
    for p in original
    for option in p.get("options", [])
)

print(option_names)

print("\nSAMPLE PRODUCTS WITHOUT SIZES:")
for p in products:
    if not p["sizes"]:
        print(p["name"], "|", p["category"])
        print("Options:", p["options"])
        break

print("\nSAMPLE PRODUCTS:")
for p in products[:3]:
    print(
        p["name"],
        "| Gender:", p["gender"],
        "| Sizes:", p["sizes"],
        "| Colours:", p["colors"]
    )
print("\nUNCLASSIFIED PRODUCTS (FIRST 25):")

for p in products:
    if not p["gender"]:
        print("\nName:", p["name"])
        print("Category:", p["category"])
        print("Tags:", p.get("tags", [])[:10])

        if sum(1 for x in products[:products.index(p)] if not x["gender"]) >= 24:
            break
print("\n\nSAMPLE PRODUCTS CLASSIFIED AS MEN:")

count = 0

for p in products:
    if p["gender"] == "Men":
        print("\nName:", p["name"])
        print("Category:", p["category"])
        print("Tags:", p.get("tags", [])[:15])

        count += 1
        if count == 15:
            break


print("\n\nGENDER COUNTS BY CATEGORY:")

gender_category = Counter(
    (p["category"], p["gender"])
    for p in products
)

for item, total in gender_category.most_common():
    print(item, ":", total)            
print("\nUNCLASSIFIED PRODUCT FIELD AUDIT")

original_path = Path(__file__).parents[1] / "nishat_full_catalogue.json"

with open(original_path, encoding="utf-8") as f:
    original = json.load(f)

unclassified_ids = {
    p["shopify_id"]
    for p in products
    if not p["gender"]
}

count = 0

for p in original:
    if str(p.get("id", "")) in unclassified_ids:
        print("\nNAME:", p.get("title"))
        print("TYPE:", p.get("product_type"))
        print("VENDOR:", p.get("vendor"))
        print("DESCRIPTION:", re.sub(
            r"<[^>]+>", " ", p.get("body_html", "")
        )[:250])
        print("TAGS:", p.get("tags", [])[:15])

        count += 1

        if count == 15:
            break  

print("\n" + "=" * 60)
print("UNCLASSIFIED PRODUCT FIELD AUDIT")
print("=" * 60)

from pathlib import Path
import json
import re

project_root = Path(__file__).resolve().parents[1]

normalized_path = project_root / "product_sync" / "data" / "nishat_firestore.json"
original_path = project_root / "nishat_full_catalogue.json"

with open(normalized_path, "r", encoding="utf-8") as f:
    normalized_products = json.load(f)

with open(original_path, "r", encoding="utf-8") as f:
    original_products = json.load(f)

unclassified_ids = {
    str(p.get("shopify_id", ""))
    for p in normalized_products
    if not p.get("gender")
}

count = 0

for p in original_products:
    if str(p.get("id", "")) in unclassified_ids:
        description = re.sub(
            r"<[^>]+>", " ", p.get("body_html", "")
        ).strip()

        print("\nNAME:", p.get("title"))
        print("TYPE:", p.get("product_type"))
        print("VENDOR:", p.get("vendor"))
        print("DESCRIPTION:", description[:300])
        print("TAGS:", p.get("tags", [])[:20])

        count += 1

        if count >= 20:
            break

print("\nDisplayed unclassified samples:", count)            
print("\nNORMALIZED PRODUCT VALIDATION")

normalized_path = (
    Path(__file__).resolve().parents[1]
    / "product_sync"
    / "data"
    / "nishat_firestore.json"
)

with open(normalized_path, "r", encoding="utf-8") as f:
    normalized = json.load(f)

print("\nSAMPLE WOMEN PRODUCTS")
for p in [x for x in normalized if x["gender"] == "Women"][:5]:
    print("\n", p["name"])
    print("Colour:", p["colors"])
    print("Fabric:", p["fabric"])

print("\nSAMPLE MEN PRODUCTS")
for p in [x for x in normalized if x["gender"] == "Men"][:5]:
    print("\n", p["name"])
    print("Colour:", p["colors"])
    print("Fabric:", p["fabric"])

print("\nKIDS PRODUCTS")
for p in [x for x in normalized if x["gender"] == "Kids"]:
    print("\n", p["name"])
    print("Description:", p["description"][:300])

print("\nUNCLASSIFIED PRODUCTS")
for p in [x for x in normalized if not x["gender"]][:10]:
    print("\n", p["name"])
    print("Category:", p["category"])
    print("Colour:", p["colors"])
    print("Fabric:", p["fabric"])