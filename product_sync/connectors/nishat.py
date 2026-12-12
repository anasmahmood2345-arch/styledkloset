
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


def sync_nishat():
    print("\nStarting Nishat Linen synchronization...")

    # STEP 1: Download the latest Nishat catalogue
    run_command(
        [
            sys.executable,
            str(PROJECT_ROOT / "download_nishat_full.py"),
        ],
        "STEP 1: Downloading Nishat Linen products",
    )

    # STEP 2: Convert products into Firestore format
    run_command(
        [
            sys.executable,
            str(
                PROJECT_ROOT
                / "product_sync"
                / "normalizers"
                / "nishat_normalizer.py"
            ),
        ],
        "STEP 2: Converting Nishat products into Firestore format",
    )

    # STEP 3: Import new and updated products into Firebase
    run_command(
        [NPM_COMMAND, "run", "import:nishat"],
        "STEP 3: Synchronizing products with Firebase",
        cwd=SCRIPTS_FOLDER,
    )

    print("\nSUCCESS: Nishat Linen synchronization completed.")


if __name__ == "__main__":
    sync_nishat()
