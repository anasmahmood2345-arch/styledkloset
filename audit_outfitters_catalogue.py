
import json
from collections import Counter

FILE = "outfitters_full_catalogue.json"

with open(FILE, "r", encoding="utf-8") as f:
    products = json.load(f)

categories = Counter()
audiences = Counter()
currencies = Counter()
option_names = Counter()

total_images = 0
total_variants = 0
available_variants = 0

missing_images = 0
missing_variants = 0
missing_descriptions = 0
missing_prices = 0

for product in products:

    categories[product.get("productType") or "Uncategorized"] += 1
    audiences[product.get("vendor") or "Unknown"] += 1

    images = product.get("images", [])
    variants = product.get("variants", [])

    total_images += len(images)
    total_variants += len(variants)

    if not images:
        missing_images += 1

    if not variants:
        missing_variants += 1

    if not product.get("descriptionHtml"):
        missing_descriptions += 1

    product_has_price = False

    for variant in variants:

        if variant.get("availableForSale"):
            available_variants += 1

        price = variant.get("price") or {}

        if price.get("amount") is not None:
            product_has_price = True

        if price.get("currencyCode"):
            currencies[price["currencyCode"]] += 1

    if not product_has_price:
        missing_prices += 1

    for option in product.get("options", []):
        option_names[option.get("name", "Unknown")] += 1


print("\n================================")
print("OUTFITTERS CATALOGUE AUDIT")
print("================================")

print("Total products:", len(products))
print("Total images:", total_images)
print("Total variants:", total_variants)
print("Available variants:", available_variants)

print("\nMISSING DATA")
print("Products without images:", missing_images)
print("Products without variants:", missing_variants)
print("Products without descriptions:", missing_descriptions)
print("Products without prices:", missing_prices)

print("\nPRODUCT CATEGORIES")
for name, count in categories.most_common():
    print(f"{name}: {count}")

print("\nAUDIENCES")
for name, count in audiences.most_common():
    print(f"{name}: {count}")

print("\nPRICE CURRENCIES")
for name, count in currencies.items():
    print(f"{name}: {count}")

print("\nPRODUCT OPTIONS")
for name, count in option_names.most_common():
    print(f"{name}: {count}")

print("\nFIRST 5 PRODUCTS")
for product in products[:5]:

    print("\n----------------------------")
    print("Name:", product.get("title"))
    print("Firestore ID:", product.get("firestore_id"))
    print("Category:", product.get("productType"))
    print("Audience:", product.get("vendor"))
    print("Images:", len(product.get("images", [])))
    print("Variants:", len(product.get("variants", [])))
    print("URL:", product.get("product_url"))

print("\nAUDIT COMPLETED")
