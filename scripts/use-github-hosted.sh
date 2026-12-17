#!/usr/bin/env bash
# Revert the macOS workflow jobs to GitHub-hosted standard runners.
# Public repositories: standard runners (including xcode-27) are free & unlimited.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

for file in "$REPO_ROOT"/.github/workflows/ci.yml \
            "$REPO_ROOT"/.github/workflows/simulator-tests.yml \
            "$REPO_ROOT"/.github/workflows/release-validation.yml; do
  python3 - "$file" <<'PY'
import pathlib
import sys

path = pathlib.Path(sys.argv[1])
text = path.read_text(encoding="utf-8")
for label in (
    "blacksmith-6vcpu-macos-27",
    "blacksmith-12vcpu-macos-27",
    "blacksmith-6vcpu-macos-26",
    "blacksmith-6vcpu-macos-latest",
    "blacksmith-12vcpu-macos-latest",
    "blacksmith-6vcpu-macos-15",
    "blacksmith-12vcpu-macos-15",
    "macos-latest",
):
    text = text.replace(f"runs-on: {label}", "runs-on: xcode-27")
path.write_text(text, encoding="utf-8")
PY
  echo "Updated $file -> xcode-27"
done

echo "All macOS jobs now target GitHub-hosted standard xcode-27 (free on public repos)."
