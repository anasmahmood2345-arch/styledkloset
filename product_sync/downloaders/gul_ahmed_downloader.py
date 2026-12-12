
import json
import re
import time
from pathlib import Path

import requests


# ==================================================
# CONFIGURATION
# ==================================================

PROJECT_ROOT = Path(__file__).resolve().parents[2]

DATA_FOLDER = PROJECT_ROOT / "product_sync" / "data"
PAGES_FOLDER = DATA_FOLDER / "gul_ahmed_graphql_pages"

OUTPUT_FILE = DATA_FOLDER / "gul_ahmed_full_catalogue_v2.json"

SHOP_DOMAIN = "uk-gulahmedshop-com.myshopify.com"
API_VERSION = "2026-10"

API_URL = f"https://{SHOP_DOMAIN}/api/{API_VERSION}/graphql.json"

PRODUCTS_PER_PAGE = 50
MAX_RETRIES = 5

HEADERS = {
    "Content-Type": "application/json",
    "User-Agent": "StyledKloset-ProductSync/1.0",
}


# ==================================================
# GRAPHQL QUERY
# ==================================================

QUERY = """
query GetProducts($first: Int!, $after: String) {
  products(first: $first, after: $after) {
    edges {
      cursor
      node {
        id
        title
        handle
        descriptionHtml
        productType
        vendor
        tags

        images(first: 100) {
          edges {
            node {
              url
              altText
            }
          }
        }

        variants(first: 100) {
          edges {
            node {
              id
              title
              sku
              availableForSale

              price {
                amount
                currencyCode
              }

              compareAtPrice {
                amount
                currencyCode
              }

              selectedOptions {
                name
                value
              }
            }
          }
        }

        options {
          name
          values
        }
      }
    }

    pageInfo {
      hasNextPage
      endCursor
    }
  }
}
"""


# ==================================================
# ID CONVERSION
# ==================================================

def extract_numeric_id(gid):

    if not gid:
        return ""

    match = re.search(r"/(\d+)$", gid)

    return match.group(1) if match else gid


# ==================================================
# CONVERT GRAPHQL PRODUCT
# ==================================================

def convert_product(node):

    product_id = extract_numeric_id(node.get("id"))

    images = []

    image_edges = (
        node.get("images", {}).get("edges", [])
    )

    for position, edge in enumerate(image_edges, start=1):

        image = edge.get("node", {})
        url = image.get("url", "")

        if url:
            images.append({
                "id": "",
                "src": url,
                "position": position,
                "alt": image.get("altText") or "",
            })

    variants = []

    variant_edges = (
        node.get("variants", {}).get("edges", [])
    )

    for edge in variant_edges:

        variant = edge.get("node", {})

        price = variant.get("price") or {}
        compare_price = variant.get("compareAtPrice") or {}

        variants.append({
            "id": extract_numeric_id(variant.get("id")),
            "title": variant.get("title", ""),
            "sku": variant.get("sku") or "",
            "available": variant.get("availableForSale", False),
            "price": price.get("amount", "0"),
            "compare_at_price": compare_price.get("amount", ""),
            "currency": price.get("currencyCode", ""),
            "option_values": variant.get("selectedOptions", []),
        })

    options = []

    for option in node.get("options", []):

        options.append({
            "name": option.get("name", ""),
            "values": option.get("values", []),
        })

    return {
        "id": product_id,
        "title": node.get("title", ""),
        "handle": node.get("handle", ""),
        "body_html": node.get("descriptionHtml", ""),
        "product_type": node.get("productType", ""),
        "vendor": node.get("vendor", ""),
        "tags": node.get("tags", []),
        "images": images,
        "variants": variants,
        "options": options,
    }


# ==================================================
# SAVE AND VERIFY PAGE
# ==================================================

def save_page(page_number, products, page_info):

    PAGES_FOLDER.mkdir(
        parents=True,
        exist_ok=True
    )

    output = PAGES_FOLDER / f"page_{page_number}.json"
    temporary = output.with_suffix(".tmp")

    data = {
        "products": products,
        "page_info": page_info,
    }

    with open(temporary, "w", encoding="utf-8") as file:

        json.dump(
            data,
            file,
            ensure_ascii=False
        )

    with open(temporary, "r", encoding="utf-8") as file:
        verified = json.load(file)

    if len(verified["products"]) != len(products):
        raise ValueError(
            f"Page {page_number} verification failed."
        )

    temporary.replace(output)


def load_page(page_number):

    path = PAGES_FOLDER / f"page_{page_number}.json"

    if not path.exists():
        return None

    try:

        with open(path, "r", encoding="utf-8") as file:
            data = json.load(file)

        products = data["products"]
        page_info = data["page_info"]

        if not isinstance(products, list):
            return None

        if not isinstance(page_info, dict):
            return None

        if not products:
            return None

        print(
            f"Page {page_number} already saved: "
            f"{len(products)} products"
        )

        return data

    except (OSError, ValueError, KeyError, json.JSONDecodeError):

        print(
            f"Page {page_number} is damaged. "
            "Downloading again."
        )

        return None


# ==================================================
# GRAPHQL REQUEST
# ==================================================

def fetch_page(session, cursor):

    payload = {
        "query": QUERY,
        "variables": {
            "first": PRODUCTS_PER_PAGE,
            "after": cursor,
        },
    }

    for attempt in range(1, MAX_RETRIES + 1):

        try:

            response = session.post(
                API_URL,
                json=payload,
                timeout=90
            )

            if response.status_code == 429 or response.status_code >= 500:
                raise requests.HTTPError(
                    f"HTTP {response.status_code}"
                )

            response.raise_for_status()

            result = response.json()

            if result.get("errors"):
                raise RuntimeError(
                    f"GraphQL errors: {result['errors']}"
                )

            data = result.get("data")

            if not data or not data.get("products"):
                raise ValueError(
                    "Unexpected GraphQL response."
                )

            return data["products"]

        except (
            requests.RequestException,
            ValueError,
            RuntimeError
        ) as error:

            print(
                f"Attempt {attempt}/{MAX_RETRIES} failed: "
                f"{error}"
            )

            if attempt == MAX_RETRIES:
                raise

            wait = min(10 * attempt, 60)

            print(f"Waiting {wait} seconds...")
            time.sleep(wait)


# ==================================================
# FINAL CATALOGUE
# ==================================================

def combine_pages():

    all_products = []
    seen_ids = set()

    duplicate_count = 0
    page_number = 1

    while True:

        path = PAGES_FOLDER / f"page_{page_number}.json"

        if not path.exists():
            break

        with open(path, "r", encoding="utf-8") as file:
            data = json.load(file)

        for product in data["products"]:

            product_id = str(product.get("id", ""))

            if not product_id:
                raise ValueError(
                    f"Product without ID on page {page_number}."
                )

            if product_id in seen_ids:
                duplicate_count += 1
                continue

            seen_ids.add(product_id)
            all_products.append(product)

        has_next = data["page_info"]["hasNextPage"]

        if not has_next:
            break

        page_number += 1

    if not all_products:
        raise RuntimeError(
            "No products were collected."
        )

    result = {
        "brand": "Gul Ahmed",
        "total_products": len(all_products),
        "products": all_products,
    }

    temporary = OUTPUT_FILE.with_suffix(".tmp")

    with open(temporary, "w", encoding="utf-8") as file:

        json.dump(
            result,
            file,
            ensure_ascii=False,
            indent=2
        )

    with open(temporary, "r", encoding="utf-8") as file:
        verified = json.load(file)

    if len(verified["products"]) != len(all_products):
        raise ValueError(
            "Final catalogue verification failed."
        )

    temporary.replace(OUTPUT_FILE)

    print("\n" + "=" * 60)
    print("GUL AHMED GRAPHQL DOWNLOAD COMPLETED")
    print("=" * 60)

    print("Unique products:", len(all_products))
    print("Duplicate IDs:", duplicate_count)
    print("Pages downloaded:", page_number)
    print("Output:", OUTPUT_FILE)


# ==================================================
# MAIN
# ==================================================

def main():

    DATA_FOLDER.mkdir(
        parents=True,
        exist_ok=True
    )

    PAGES_FOLDER.mkdir(
        parents=True,
        exist_ok=True
    )

    session = requests.Session()
    session.headers.update(HEADERS)

    print("=" * 60)
    print("GUL AHMED - SHOPIFY GRAPHQL DOWNLOADER")
    print("=" * 60)

    cursor = None
    page_number = 1

    while True:

        existing = load_page(page_number)

        if existing is not None:

            page_info = existing["page_info"]

        else:

            print(
                f"\nDownloading GraphQL page {page_number}..."
            )

            response = fetch_page(session, cursor)

            edges = response.get("edges", [])

            products = [
                convert_product(edge["node"])
                for edge in edges
            ]

            page_info = response.get("pageInfo", {})

            if not products:
                raise RuntimeError(
                    f"Unexpected empty page {page_number}."
                )

            if not page_info.get("endCursor"):
                raise RuntimeError(
                    "Missing pagination cursor."
                )

            save_page(
                page_number,
                products,
                page_info
            )

            print(
                f"Saved and verified: {len(products)} products"
            )

            time.sleep(1)

        if not page_info.get("hasNextPage"):
            break

        cursor = page_info.get("endCursor")

        if not cursor:
            raise RuntimeError(
                "Pagination cursor missing."
            )

        page_number += 1

    combine_pages()

    session.close()


if __name__ == "__main__":
    main()
