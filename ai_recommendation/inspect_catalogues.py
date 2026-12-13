
import json
from pathlib import Path
from collections import Counter
from statistics import median

FILES = {
    "Outfitters": Path("outfitters_firestore_api.json"),
    "Nishat Linen": Path("product_sync/data/nishat_firestore.json"),
    "Gul Ahmed": Path("product_sync/data/gul_ahmed_firestore.json"),
}

FIELDS = [
    "image_url", "price_pkr", "colors", "sizes",
    "fabric", "style", "season", "pattern",
    "fit", "occasion", "gender"
]

all_ids = []

for brand, path in FILES.items():
    with path.open("r", encoding="utf-8") as file:
        data = json.load(file)

    products = data["products"] if isinstance(data, dict) else data

    print("\n" + "=" * 60)
    print("BRAND:", brand)
    print("PRODUCT COUNT:", len(products))

    all_ids.extend(
        str(p.get("id", "")).strip()
        for p in products
        if p.get("id")
    )

    missing = Counter()
    prices = []
    invalid_prices = 0

    for product in products:
        for field in FIELDS:
            value = product.get(field)

            if value is None or value == "" or value == []:
                missing[field] += 1

        try:
            price = float(product.get("price_pkr"))
            if price > 0:
                prices.append(price)
            else:
                invalid_prices += 1
        except (TypeError, ValueError):
            invalid_prices += 1

    print("\nMISSING ATTRIBUTE COUNTS:")
    for field in FIELDS:
        print(f"{field}: {missing[field]}")

    print("\nPRICE AUDIT:")
    print("Valid positive prices:", len(prices))
    print("Invalid or non-positive prices:", invalid_prices)

    if prices:
        print("Minimum:", min(prices))
        print("Median:", median(prices))
        print("Maximum:", max(prices))
        print("Prices at or below PKR 1:", sum(p <= 1 for p in prices))

print("\n" + "=" * 60)
print("GLOBAL ID AUDIT")
print("Total IDs:", len(all_ids))
print("Unique IDs:", len(set(all_ids)))
print("Duplicate IDs:", len(all_ids) - len(set(all_ids)))
