#!/usr/bin/env bash
# Copy the canonical GitHub workflows to the top-level workflows/ directory.
# Run after editing .github/workflows/*.yml; `--check` verifies they match.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CHECK=0
[[ "${1:-}" == "--check" ]] && CHECK=1

for name in ci.yml simulator-tests.yml release-validation.yml; do
  src="$REPO_ROOT/.github/workflows/$name"
  dst="$REPO_ROOT/workflows/$name"
  if [[ "$CHECK" == "1" ]]; then
    if ! diff -q "$src" "$dst" >/dev/null 2>&1; then
      echo "Mismatch: $name differs between .github/workflows/ and workflows/. Run scripts/sync-workflows.sh" >&2
      exit 1
    fi
  else
    mkdir -p "$REPO_ROOT/workflows"
    cp "$src" "$dst"
    echo "Synced $name"
  fi
done

if [[ "$CHECK" == "1" ]]; then
  echo "workflows/ copies are in sync."
fi
