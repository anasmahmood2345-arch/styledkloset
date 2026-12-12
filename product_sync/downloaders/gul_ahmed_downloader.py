
import json
import time
from pathlib import Path

import requests


PROJECT_ROOT = Path(__file__).resolve().parents[2]
DATA_FOLDER = PROJECT_ROOT / "product_sync" / "data"

PAGES_FOLDER = DATA_FOLDER / "gul_ahmed_pages"
OUTPUT_FILE = DATA_FOLDER / "gul_ahmed_full_catalogue_v2.json"

API_URL = "https://www.gulahmedshop.com/products.json"

PER_PAGE = 250
LAST_PAGE = 30
MAX_RETRIES = 6

HEADERS = {"User-Agent": "Mozilla/5.0"}


def save_page(page, products):
    PAGES_FOLDER.mkdir(parents=True, exist_ok=True)

    output = PAGES_FOLDER / f"page_{page}.json"
    temporary = PAGES_FOLDER / f"page_{page}.tmp"

    content = json.dumps(
        products,
        ensure_ascii=False
    ).encode("utf-8")

    # Validate before saving.
    json.loads(content.decode("utf-8"))

    with open(temporary, "wb") as file:
        file.write(content)
        file.flush()

    # Verify the saved temporary file.
    with open(temporary, "rb") as file:
        saved_data = json.load(file)

    if len(saved_data) != len(products):
        raise ValueError(f"Page {page} verification failed.")

    temporary.replace(output)


def load_page(page):
    path = PAGES_FOLDER / f"page_{page}.json"

    if not path.exists():
        return None

    try:
        with open(path, "r", encoding="utf-8") as file:
            products = json.load(file)

        if not isinstance(products, list):
            return None

        print(f"Page {page} already saved: {len(products)} products")
        return products

    except (json.JSONDecodeError, OSError):
        print(f"Page {page} is damaged. Downloading again.")
        return None


def download_page(session, page):
    for attempt in range(1, MAX_RETRIES + 1):
        try:
            response = session.get(
                API_URL,
                params={"limit": PER_PAGE, "page": page},
                headers=HEADERS,
                timeout=60
            )

            if response.status_code == 429 or response.status_code >= 500:
                raise requests.HTTPError(
                    f"HTTP {response.status_code}"
                )

            response.raise_for_status()

            data = response.json()
            products = data.get("products", [])

            if not isinstance(products, list):
                raise ValueError("Unexpected API response.")

            return products

        except (requests.RequestException, ValueError) as error:
            print(
                f"Page {page}, attempt {attempt}/{MAX_RETRIES}: {error}"
            )

            if attempt == MAX_RETRIES:
                raise

            wait = min(10 * attempt, 60)
            print(f"Waiting {wait} seconds...")
            time.sleep(wait)


def main():
    PAGES_FOLDER.mkdir(parents=True, exist_ok=True)

    session = requests.Session()

    print("=" * 60)
    print("GUL AHMED - SAFE PAGE-BY-PAGE DOWNLOAD")
    print("=" * 60)

    for page in range(1, LAST_PAGE + 1):
        existing = load_page(page)

        if existing is not None:
            continue

        print(f"\nDownloading page {page}...")

        products = download_page(session, page)

        if not products:
            raise RuntimeError(
                f"Unexpected empty page {page}. Download stopped."
            )

        save_page(page, products)

        print(f"Saved and verified: {len(products)} products")

        time.sleep(2)

    print("\nChecking final page boundary...")

    page_31 = load_page(31)

    if page_31 is None:
        page_31 = download_page(session, 31)
        save_page(31, page_31)

    if page_31:
        raise RuntimeError(
            "Page 31 contains products. Update LAST_PAGE before combining."
        )

    all_products = []
    seen_ids = set()
    duplicate_count = 0
    page_counts = {}

    for page in range(1, LAST_PAGE + 1):
        path = PAGES_FOLDER / f"page_{page}.json"

        with open(path, "r", encoding="utf-8") as file:
            products = json.load(file)

        page_counts[page] = len(products)

        for product in products:
            product_id = product.get("id")

            if product_id is None:
                raise ValueError(
                    f"Product without ID found on page {page}."
                )

            product_id = str(product_id)

            if product_id in seen_ids:
                duplicate_count += 1
                continue

            seen_ids.add(product_id)
            all_products.append(product)

    result = {
        "brand": "Gul Ahmed",
        "total_products": len(all_products),
        "products": all_products
    }

    temporary_output = OUTPUT_FILE.with_suffix(".tmp")

    with open(temporary_output, "w", encoding="utf-8") as file:
        json.dump(result, file, ensure_ascii=False)

    # Verify the complete output before finalizing it.
    with open(temporary_output, "r", encoding="utf-8") as file:
        verified = json.load(file)

    if len(verified["products"]) != len(all_products):
        raise ValueError("Final catalogue verification failed.")

    temporary_output.replace(OUTPUT_FILE)

    print("\n" + "=" * 60)
    print("GUL AHMED DOWNLOAD COMPLETED")
    print("=" * 60)
    print("Products across pages:", sum(page_counts.values()))
    print("Unique products:", len(all_products))
    print("Duplicate IDs:", duplicate_count)
    print("Page counts:", page_counts)
    print("Page 31:", len(page_31))
    print("Verified output:", OUTPUT_FILE)


if __name__ == "__main__":
    main()
