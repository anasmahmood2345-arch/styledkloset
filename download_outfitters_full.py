
import requests
import json
import time
import os

# --------------------------------------------------
# OUTFITTERS SHOPIFY STOREFRONT API
# --------------------------------------------------

SHOP = "outfitterspk.myshopify.com"
API_VERSION = "2026-10"

API_URL = (
    f"https://{SHOP}/api/{API_VERSION}/graphql.json"
)

OUTPUT_FILE = "outfitters_full_catalogue.json"

PRODUCTS_PER_PAGE = 25
MAX_RETRIES = 5

session = requests.Session()

session.headers.update({
    "Content-Type": "application/json",
    "Accept": "application/json"
})


# --------------------------------------------------
# GRAPHQL REQUEST FUNCTION
# --------------------------------------------------

def graphql_request(query, variables=None):

    payload = {
        "query": query,
        "variables": variables or {}
    }

    for attempt in range(MAX_RETRIES):

        try:
            response = session.post(
                API_URL,
                json=payload,
                timeout=60
            )

            if response.status_code == 429:
                wait = int(
                    response.headers.get("Retry-After", 5)
                )
                print(f"Rate limited. Waiting {wait} seconds...")
                time.sleep(wait)
                continue

            if response.status_code >= 500:
                wait = 2 ** attempt
                print(f"Server error. Retrying in {wait}s...")
                time.sleep(wait)
                continue

            response.raise_for_status()

            result = response.json()

            if "errors" in result:
                errors = result["errors"]

                error_text = json.dumps(errors)

                if "throttled" in error_text.lower():
                    wait = 2 ** attempt
                    print(f"API throttled. Waiting {wait}s...")
                    time.sleep(wait)
                    continue

                raise Exception(
                    f"GraphQL error: {error_text}"
                )

            return result["data"]

        except requests.RequestException as error:

            if attempt == MAX_RETRIES - 1:
                raise

            wait = 2 ** attempt

            print(f"Request failed: {error}")
            print(f"Retrying in {wait}s...")

            time.sleep(wait)

    raise Exception("Maximum API retries exceeded.")


# --------------------------------------------------
# MAIN PRODUCT QUERY
# --------------------------------------------------

PRODUCTS_QUERY = """
query GetProducts($after: String) {
    products(first: 25, after: $after) {
        edges {
            cursor
            node {
                id
                title
                handle
                vendor
                productType
                descriptionHtml
                tags

                featuredImage {
                    url
                    altText
                }

                options {
                    name
                    values
                }

                images(first: 100) {
                    edges {
                        node {
                            url
                            altText
                        }
                    }
                    pageInfo {
                        hasNextPage
                        endCursor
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
                    pageInfo {
                        hasNextPage
                        endCursor
                    }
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


# --------------------------------------------------
# EXTRA IMAGE PAGES
# --------------------------------------------------

IMAGES_QUERY = """
query GetMoreImages($id: ID!, $after: String) {
    product(id: $id) {
        images(first: 100, after: $after) {
            edges {
                node {
                    url
                    altText
                }
            }
            pageInfo {
                hasNextPage
                endCursor
            }
        }
    }
}
"""


# --------------------------------------------------
# EXTRA VARIANT PAGES
# --------------------------------------------------

VARIANTS_QUERY = """
query GetMoreVariants($id: ID!, $after: String) {
    product(id: $id) {
        variants(first: 100, after: $after) {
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
            pageInfo {
                hasNextPage
                endCursor
            }
        }
    }
}
"""


# --------------------------------------------------
# FETCH ALL IMAGES FOR ONE PRODUCT
# --------------------------------------------------

def fetch_all_images(product_id, connection):

    images = [
        edge["node"] for edge in connection["edges"]
    ]

    page_info = connection["pageInfo"]

    while page_info["hasNextPage"]:

        data = graphql_request(
            IMAGES_QUERY,
            {
                "id": product_id,
                "after": page_info["endCursor"]
            }
        )

        connection = data["product"]["images"]

        images.extend([
            edge["node"] for edge in connection["edges"]
        ])

        page_info = connection["pageInfo"]

        time.sleep(0.2)

    return images


# --------------------------------------------------
# FETCH ALL VARIANTS FOR ONE PRODUCT
# --------------------------------------------------

def fetch_all_variants(product_id, connection):

    variants = [
        edge["node"] for edge in connection["edges"]
    ]

    page_info = connection["pageInfo"]

    while page_info["hasNextPage"]:

        data = graphql_request(
            VARIANTS_QUERY,
            {
                "id": product_id,
                "after": page_info["endCursor"]
            }
        )

        connection = data["product"]["variants"]

        variants.extend([
            edge["node"] for edge in connection["edges"]
        ])

        page_info = connection["pageInfo"]

        time.sleep(0.2)

    return variants


# --------------------------------------------------
# DOWNLOAD COMPLETE CATALOGUE
# --------------------------------------------------

def download_catalogue():

    all_products = []
    after = None

    page_number = 1

    print("\nStarting Outfitters catalogue download...\n")

    while True:

        print(f"Fetching product page {page_number}...")

        data = graphql_request(
            PRODUCTS_QUERY,
            {"after": after}
        )

        connection = data["products"]

        edges = connection["edges"]

        if not edges:
            break

        for edge in edges:

            product = edge["node"]

            product_id = product["id"]

            print(f"  Processing: {product['title']}")

            # Fetch all product images
            product["images"] = fetch_all_images(
                product_id,
                product["images"]
            )

            # Fetch all product variants
            product["variants"] = fetch_all_variants(
                product_id,
                product["variants"]
            )

            # Add StyledKloset-friendly fields
            product["brand"] = "Outfitters"

            product["product_url"] = (
                "https://outfitters.com.pk/products/"
                + product["handle"]
            )

            product["firestore_id"] = (
                "outfitters_"
                + product_id.split("/")[-1]
            )

            all_products.append(product)

        print(
            f"Page {page_number} complete. "
            f"Products collected: {len(all_products)}"
        )

        page_info = connection["pageInfo"]

        if not page_info["hasNextPage"]:
            break

        after = page_info["endCursor"]

        page_number += 1

        time.sleep(0.5)

    return all_products


# --------------------------------------------------
# SAVE JSON FILE
# --------------------------------------------------

def save_catalogue(products):

    with open(
        OUTPUT_FILE,
        "w",
        encoding="utf-8"
    ) as file:

        json.dump(
            products,
            file,
            indent=2,
            ensure_ascii=False
        )

    print("\n----------------------------------")
    print("DOWNLOAD COMPLETED")
    print("----------------------------------")

    print(f"Total products: {len(products)}")

    unique_ids = {
        product["id"] for product in products
    }

    print(f"Unique product IDs: {len(unique_ids)}")

    print(
        f"Duplicate IDs: {len(products) - len(unique_ids)}"
    )

    print(f"Saved file: {os.path.abspath(OUTPUT_FILE)}")


# --------------------------------------------------
# MAIN
# --------------------------------------------------

if __name__ == "__main__":

    try:

        products = download_catalogue()

        save_catalogue(products)

    except Exception as error:

        print("\nDOWNLOAD FAILED")
        print(error)

        print(
            "\nYour existing catalogue files have not been changed."
        )
