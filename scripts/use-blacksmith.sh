#!/usr/bin/env bash
# Rewrite the three macOS workflow jobs to use Blacksmith's 6-vCPU macOS 27 runner.
#
# Blacksmith is OPTIONAL and organisation-only. Before using it:
#   1. Install the Blacksmith GitHub App on the organisation that owns the repo.
#   2. In Blacksmith, open Settings -> Spend limits and add a $0 limit with
#      "When reached: Block new work". Jobs already running when free credit
#      runs out will finish and bill; blocked jobs bill nothing.
#   3. Expect only 150 macOS minutes/month free (3,000 x64 2-vCPU minutes / 20).
#
# The repo is public-GitHub-hosted by default; run scripts/use-github-hosted.sh
# to switch back. Literal runner labels are used because runs-on expressions
# left jobs queued in our organisation tests.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TARGET="${1:-blacksmith-6vcpu-macos-27}"

case "$TARGET" in
  blacksmith-6vcpu-macos-27|blacksmith-12vcpu-macos-27|blacksmith-6vcpu-macos-26) ;;
  *)
    echo "Refusing unknown Blacksmith label: $TARGET" >&2
    echo "Use one of: blacksmith-6vcpu-macos-27, blacksmith-12vcpu-macos-27, blacksmith-6vcpu-macos-26" >&2
    exit 2
    ;;
esac

for file in "$REPO_ROOT"/.github/workflows/ci.yml \
            "$REPO_ROOT"/.github/workflows/simulator-tests.yml \
            "$REPO_ROOT"/.github/workflows/release-validation.yml; do
  # Only replace the macOS job labels; ubuntu-latest and windows-latest stay put.
  python3 - "$file" "$TARGET" <<'PY'
import pathlib
import sys

path = pathlib.Path(sys.argv[1])
target = sys.argv[2]
text = path.read_text(encoding="utf-8")
text = text.replace("runs-on: xcode-27", f"runs-on: {target}")
text = text.replace("runs-on: macos-latest", f"runs-on: {target}")
path.write_text(text, encoding="utf-8")
PY
  echo "Updated $file -> $TARGET"
done

echo
echo "Reminder: set a \$0 blocking spend limit in Blacksmith before pushing."
echo "Then verify with: bash scripts/use-github-hosted.sh (to revert) or push and watch Actions."
