
import requests

url = "https://outfitters.com.pk/products.json"

params = {
    "limit": 5,
    "page": 1
}

headers = {
    "User-Agent": "Mozilla/5.0"
}

try:
    response = requests.get(
        url,
        params=params,
        headers=headers,
        timeout=30
    )

    print("Status code:", response.status_code)
    response.raise_for_status()

    data = response.json()
    products = data.get("products", [])

    print("Products received:", len(products))

    for product in products:
        print("\n-------------------------")
        print("ID:", product.get("id"))
        print("Name:", product.get("title"))
        print("Category:", product.get("product_type"))
        print("Audience:", product.get("vendor"))
        print("Price:", product.get("variants", [{}])[0].get("price"))
        print("Handle:", product.get("handle"))

    print("\nConnection successful!")

except Exception as error:
    print("Error:", error)
