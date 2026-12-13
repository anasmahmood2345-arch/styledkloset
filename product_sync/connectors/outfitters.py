
import os
import subprocess
import sys
from pathlib import Path


PROJECT_ROOT = Path(__file__).resolve().parents[2]
SCRIPTS_FOLDER = PROJECT_ROOT / "scripts"
NORMALIZER = PROJECT_ROOT / "product_sync" / "normalizers" / "outfitters_normalizer.py"

NPM_COMMAND = "npm.cmd" if os.name == "nt" else "npm"


def run_command(command, description, cwd=None):
    print(f"\n{'=' * 55}")
    print(description)
    print("=" * 55)

    subprocess.run(
        command,
        cwd=cwd or PROJECT_ROOT,
        check=True,
    )


def sync_outfitters():
    print("\nStarting Outfitters synchronization...")

    # STEP 1: Download the latest Outfitters catalogue
    run_command(
        [
            sys.executable,
            str(PROJECT_ROOT / "download_outfitters_full.py"),
        ],
        "STEP 1: Downloading Outfitters products",
    )

    # STEP 2: Normalize products into Firestore format
    run_command(
        [
            sys.executable,
            str(NORMALIZER),
        ],
        "STEP 2: Normalizing Outfitters products",
    )

    # STEP 3: Import new and updated products into Firebase
    run_command(
        [NPM_COMMAND, "run", "import:outfitters"],
        "STEP 3: Synchronizing products with Firebase",
        cwd=SCRIPTS_FOLDER,
    )

    print("\nSUCCESS: Outfitters synchronization completed.")


if __name__ == "__main__":
    sync_outfitters()
