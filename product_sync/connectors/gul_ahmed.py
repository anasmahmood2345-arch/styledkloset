
import os
import subprocess
import sys
from pathlib import Path


PROJECT_ROOT = Path(__file__).resolve().parents[2]
SCRIPTS_FOLDER = PROJECT_ROOT / "scripts"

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


def sync_gul_ahmed():
    print("\nStarting Gul Ahmed synchronization...")

    # STEP 1: Download the latest Gul Ahmed catalogue
    run_command(
        [
            sys.executable,
            str(
                PROJECT_ROOT
                / "product_sync"
                / "downloaders"
                / "gul_ahmed_downloader.py"
            ),
        ],
        "STEP 1: Downloading Gul Ahmed products",
    )

    # STEP 2: Convert products into Firestore format
    run_command(
        [
            sys.executable,
            str(
                PROJECT_ROOT
                / "product_sync"
                / "normalizers"
                / "gul_ahmed_normalizer.py"
            ),
        ],
        "STEP 2: Converting Gul Ahmed products into Firestore format",
    )

    # STEP 3: Import new and updated products into Firebase
    run_command(
        [NPM_COMMAND, "run", "import:gulahmed"],
        "STEP 3: Synchronizing Gul Ahmed products with Firebase",
        cwd=SCRIPTS_FOLDER,
    )

    print("\nSUCCESS: Gul Ahmed synchronization completed.")


if __name__ == "__main__":
    sync_gul_ahmed()
