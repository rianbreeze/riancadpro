
import os
import subprocess as sp
import sys
from pathlib import Path

def main():
    root = Path(__file__).resolve().parent
    lock = root / "requirements.lock"

    if not lock.exists():
        print("requirements.lock not found")
        sys.exit(1)

    flags = []

    sp.run(
        [
            "uv",
            "pip",
            "install",
            "--dry-run",
            "--system",
            *flags,
            "--require-hashes",
            "--no-deps",
            "-r",
            str(lock),
        ],
        check=True,
        stderr=None,
    )

if __name__ == "__main__":
    main()
