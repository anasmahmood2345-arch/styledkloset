
import json
import time
import requests
from pathlib import Path

BASE_URL = "https://nishatlinen.com/products.json"

ROOT = Path(__file__).parent
CHECKPOINT_FILE = ROOT / "nishat_download_checkpoint.json"
OUTPUT_FILE = ROOT / "nishat_full_catalogue.json"

HEADERS = {
    "User-Agent": "Mozilla/5.0"
}

PRODUCTS_PER_PAGE = 250
MAX_RETRIES = 5

session = requests.Session()
session.headers.update(HEADERS)

# Resume from the previous checkpoint if available.
if CHECKPOINT_FILE.exists():
    with open(CHECKPOINT_FILE, "r", encoding="utf-8") as file:
        checkpoint = json.load(file)

    all_products = checkpoint["products"]
    page = checkpoint["next_page"]

    print(f"Resuming from page {page}...")
    print(f"Previously saved products: {len(all_products)}")

else:
    all_products = {}
    page = 1

print("\nNISHAT LINEN CATALOGUE DOWNLOADER")
print("=" * 55)

while True:
    print(f"\nDownloading page {page}...")

    params = {
        "limit": PRODUCTS_PER_PAGE,
        "page": page
    }

    products = None

    for attempt in range(1, MAX_RETRIES + 1):
        try:
            response = session.get(
                BASE_URL,
                params=params,
                timeout=60
            )

            if response.status_code == 429:
                retry_after = response.headers.get("Retry-After")

                if retry_after and retry_after.isdigit():
                    wait_time = int(retry_after)
                else:
                    wait_time = min(60 * attempt, 300)

                print(
                    f"Rate limited. Waiting {wait_time} seconds. "
                    f"Attempt {attempt}/{MAX_RETRIES}"
                )

                time.sleep(wait_time)
                continue

            response.raise_for_status()
            products = response.json().get("products", [])
            break

        except Exception as error:
            print(f"Attempt {attempt} failed: {error}")

            if attempt < MAX_RETRIES:
                time.sleep(15 * attempt)

    if products is None:
        print("\nDownload paused. Your checkpoint is preserved.")
        print("Run this script again later to resume.")
        break

    if not products:
        print("\nNo more products found.")
        break

    new_count = 0

    for product in products:
        product_id = str(product.get("id", "")).strip()

        if product_id and product_id not in all_products:
            all_products[product_id] = product
            new_count += 1

    print("Products received:", len(products))
    print("New unique products:", new_count)
    print("Total unique products:", len(all_products))

    # Save after every successful page.
    checkpoint = {
        "next_page": page + 1,
        "products": all_products
    }

    with open(CHECKPOINT_FILE, "w", encoding="utf-8") as file:
        json.dump(checkpoint, file, ensure_ascii=False)

    print("Checkpoint saved successfully.")

    if len(products) < PRODUCTS_PER_PAGE:
        print("\nLast catalogue page reached.")
        break

    if new_count == 0:
        print("\nNo new products found. Stopping pagination.")
        break

    page += 1
    time.sleep(10)


# Create final catalogue after reaching the last page.
if products is not None and (
    len(products) < PRODUCTS_PER_PAGE or new_count == 0
):
    final_products = list(all_products.values())

    with open(OUTPUT_FILE, "w", encoding="utf-8") as file:
        json.dump(
            final_products,
            file,
            ensure_ascii=False,
            indent=2
        )

    print("\n" + "=" * 55)
    print("NISHAT LINEN DOWNLOAD COMPLETED")
    print("Total unique products:", len(final_products))
    print("Output file:", OUTPUT_FILE)
    print("=" * 55)
