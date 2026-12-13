"""Compatibility entrypoint for the maintained cross-platform browser suite."""
from pathlib import Path
import subprocess
import sys

root = Path(__file__).resolve().parents[1]
raise SystemExit(subprocess.call(["node", str(root / "tests/browser.mjs"), "--suite=startup", *sys.argv[1:]], cwd=root))