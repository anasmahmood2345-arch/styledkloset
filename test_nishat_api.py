
import requests

BASE_URL = "https://nishatlinen.com"

ENDPOINTS = [
    f"{BASE_URL}/products.json?limit=1",
    f"{BASE_URL}/collections/all/products.json?limit=1",
]

headers = {
    "User-Agent": "Mozilla/5.0"
}

for url in ENDPOINTS:
    print("\nTesting:", url)

    try:
        response = requests.get(
            url,
            headers=headers,
            timeout=30
        )

        print("HTTP Status:", response.status_code)

        if response.status_code == 200:
            data = response.json()
            products = data.get("products", [])

            if products:
                product = products[0]

                print("SUCCESS: Product feed accessible")
                print("Product:", product.get("title"))
                print("Product ID:", product.get("id"))
                print("Variants:", len(product.get("variants", [])))
                print("Images:", len(product.get("images", [])))
            else:
                print("Feed accessible, but no products returned.")
        else:
            print("Response:", response.text[:300])

    except Exception as error:
        print("ERROR:", error)
