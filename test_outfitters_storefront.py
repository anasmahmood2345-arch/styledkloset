
import requests
import time

API_URL = (
    "https://outfitterspk.myshopify.com/"
    "api/2026-10/graphql.json"
)

QUERY = """
query GetProducts($after: String) {
  products(first: 100, after: $after) {
    edges {
      cursor
      node {
        id
        title
      }
    }
    pageInfo {
      hasNextPage
      endCursor
    }
  }
}
"""

def main():
    cursor = None
    all_ids = set()
    total_records = 0
    page = 1

    while True:
        response = requests.post(
            API_URL,
            json={
                "query": QUERY,
                "variables": {"after": cursor}
            },
            headers={"Content-Type": "application/json"},
            timeout=60
        )

        print("HTTP Status:", response.status_code)
        response.raise_for_status()

        data = response.json()

        if data.get("errors"):
            print("GraphQL errors:", data["errors"])
            break

        result = data["data"]["products"]
        edges = result["edges"]

        for edge in edges:
            product = edge["node"]
            total_records += 1
            all_ids.add(product["id"])

        print(
            f"Page {page}: {len(edges)} products | "
            f"Total retrieved: {total_records}"
        )

        page_info = result["pageInfo"]

        if not page_info["hasNextPage"]:
            break

        cursor = page_info["endCursor"]
        page += 1

        time.sleep(1)

    print("\n========== FINAL RESULTS ==========")
    print("Total records retrieved:", total_records)
    print("Unique product IDs:", len(all_ids))
    print("Duplicate IDs:", total_records - len(all_ids))


if __name__ == "__main__":
    main()
