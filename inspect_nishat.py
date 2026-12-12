
import json
from pathlib import Path

file_path = Path("nishat_full_catalogue.json")

with open(file_path, "r", encoding="utf-8") as file:
    products = json.load(file)

print("=" * 55)
print("NISHAT LINEN DATASET AUDIT")
print("=" * 55)

print("\nTotal products:", len(products))

if products:
    product = products[0]

    print("\nFIRST PRODUCT:")
    print("Name:", product.get("title"))
    print("ID:", product.get("id"))
    print("Vendor:", product.get("vendor"))
    print("Product type:", product.get("product_type"))
    print("Price:", product.get("variants", [{}])[0].get("price"))
    print("Currency:", product.get("variants", [{}])[0].get("currency"))
    print("Images:", len(product.get("images", [])))
    print("Variants:", len(product.get("variants", [])))

    print("\nALL AVAILABLE FIELDS:")
    for key in product.keys():
        print("-", key)

image_count = sum(
    1 for p in products if p.get("images")
)

variant_count = sum(
    1 for p in products if p.get("variants")
)

missing_ids = sum(
    1 for p in products if not p.get("id")
)

missing_images = sum(
    1 for p in products if not p.get("images")
)

missing_prices = sum(
    1 for p in products
    if not p.get("variants")
    or not any(v.get("price") for v in p.get("variants", []))
)

print("\nDATA QUALITY:")
print("Products with images:", image_count)
print("Products with variants:", variant_count)
print("Missing IDs:", missing_ids)
print("Missing images:", missing_images)
print("Missing prices:", missing_prices)

print("\n" + "=" * 55)
print("DETAILED PRODUCT STRUCTURE")
print("=" * 55)

sample = products[0]

print("\nTAGS:")
print(sample.get("tags"))

print("\nOPTIONS:")
print(json.dumps(sample.get("options"), indent=2))

print("\nFIRST TWO VARIANTS:")
print(json.dumps(sample.get("variants", [])[:2], indent=2))

print("\nFIRST TWO IMAGES:")
print(json.dumps(sample.get("images", [])[:2], indent=2))
