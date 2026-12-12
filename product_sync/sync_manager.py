
from connectors.outfitters import sync_outfitters
from connectors.nishat import sync_nishat
from connectors.gul_ahmed import sync_gul_ahmed


def sync_all_brands():
    print("\n" + "=" * 60)
    print("       STYLEDKLOSET - PRODUCT SYNCHRONIZATION")
    print("=" * 60)

    brand_syncs = [
        ("Outfitters", sync_outfitters),
        ("Nishat Linen", sync_nishat),
        ("Gul Ahmed", sync_gul_ahmed),
    ]

    failed_brands = []

    for brand_name, sync_function in brand_syncs:
        print(f"\nStarting {brand_name} synchronization...")

        try:
            sync_function()
            print(f"\nSUCCESS: {brand_name} synchronization completed.")

        except Exception as error:
            print(f"\nERROR syncing {brand_name}: {error}")
            failed_brands.append(brand_name)

    print("\n" + "=" * 60)
    print("PRODUCT SYNCHRONIZATION SUMMARY")
    print("=" * 60)

    if failed_brands:
        print("Failed brands:", ", ".join(failed_brands))
        print("Some brand synchronizations failed.")
        raise SystemExit(1)

    print("All three brands synchronized successfully.")


if __name__ == "__main__":
    sync_all_brands()
