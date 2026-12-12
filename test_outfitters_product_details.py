
import requests
import json

API_URL = (
    "https://outfitterspk.myshopify.com/"
    "api/2026-10/graphql.json"
)

QUERY = """
{
  products(first: 5) {
    edges {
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

        images(first: 10) {
          edges {
            node {
              url
              altText
            }
          }
        }

        options {
          name
          values
        }

        variants(first: 50) {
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
          }
        }
      }
    }
  }
}
"""

def main():
    response = requests.post(
        API_URL,
        json={"query": QUERY},
        headers={"Content-Type": "application/json"},
        timeout=60
    )

    print("HTTP Status:", response.status_code)
    response.raise_for_status()

    data = response.json()

    if data.get("errors"):
        print("GraphQL errors:")
        print(json.dumps(data["errors"], indent=2))
        return

    products = [
        edge["node"]
        for edge in data["data"]["products"]["edges"]
    ]

    with open(
        "outfitters_api_sample.json",
        "w",
        encoding="utf-8"
    ) as file:
        json.dump(products, file, indent=2, ensure_ascii=False)

    print("\nPRODUCT DETAIL TEST SUCCESSFUL")
    print("Products received:", len(products))

    for product in products:
        variants = product["variants"]["edges"]
        images = product["images"]["edges"]

        available = sum(
            1 for item in variants
            if item["node"]["availableForSale"]
        )

        print("\n---------------------------")
        print("Name:", product["title"])
        print("ID:", product["id"])
        print("Category:", product["productType"])
        print("Audience:", product["vendor"])
        print("Images:", len(images))
        print("Options:", product["options"])
        print("Variants:", len(variants))
        print("Available variants:", available)
        print(
            "More variants available:",
            product["variants"]["pageInfo"]["hasNextPage"]
        )

    print("\nSaved: outfitters_api_sample.json")


if __name__ == "__main__":
    main()
