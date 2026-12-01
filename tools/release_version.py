"""Shared paths for current release tooling."""
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
VERSION = (ROOT / "VERSION").read_text(encoding="ascii").strip()
if not re.fullmatch(r"[0-9]+[.][0-9]+[.][0-9]+", VERSION):
    raise ValueError("VERSION must contain major.minor.patch")

BUILD = ROOT / ".tools" / "build" / f"client-{VERSION}"
STAGE = ROOT / "dist" / f"TLBBClient-{VERSION}"
VERIFICATION = ROOT / "artifacts" / f"release-verification-{VERSION}.json"
