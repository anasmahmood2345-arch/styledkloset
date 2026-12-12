
import requests
import time

BASE_URL = "https://nishatlinen.com/products.json"

headers = {
    "User-Agent": "Mozilla/5.0"
}

for page in [1, 2]:
    params = {
        "limit": 250,
        "page": page
    }

    print(f"\nTesting page {page}...")

    try:
        response = requests.get(
            BASE_URL,
            params=params,
            headers=headers,
            timeout=30
        )

        print("HTTP Status:", response.status_code)

        if response.status_code == 200:
            products = response.json().get("products", [])

            print("Products returned:", len(products))

            if products:
                print("First product:", products[0].get("title"))
                print("Last product:", products[-1].get("title"))

        else:
            print("Response:", response.text[:300])

        time.sleep(3)

    except Exception as error:
        print("ERROR:", error)
