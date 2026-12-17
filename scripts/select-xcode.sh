#!/usr/bin/env bash
# Select an installed Xcode 27+ bundle when the runner default is older.
# GitHub-hosted `xcode-27` and Blacksmith macOS 27 images already default to
# Xcode 27, so this normally exits immediately without changing anything.
set -euo pipefail

REQUIRED_MAJOR="${REQUIRE_XCODE_MAJOR:-27}"
CURRENT_DEVELOPER_DIR="${DEVELOPER_DIR:-$(xcode-select -p 2>/dev/null || true)}"

version_of() {
  "$1/usr/bin/xcodebuild" -version 2>/dev/null | awk '/^Xcode / { print $2; exit }' || true
}

if [[ -n "$CURRENT_DEVELOPER_DIR" && -x "$CURRENT_DEVELOPER_DIR/usr/bin/xcodebuild" ]]; then
  CURRENT_VERSION="$(version_of "$CURRENT_DEVELOPER_DIR")"
  if [[ -n "$CURRENT_VERSION" && "${CURRENT_VERSION%%.*}" -ge "$REQUIRED_MAJOR" ]]; then
    echo "Using active Xcode $CURRENT_VERSION at $CURRENT_DEVELOPER_DIR"
    exit 0
  fi
  echo "Active Xcode ${CURRENT_VERSION:-unknown} is older than $REQUIRED_MAJOR; searching /Applications."
fi

BEST_APP=""
BEST_VERSION=""
shopt -s nullglob
for APP in /Applications/Xcode_*.app /Applications/Xcode.app; do
  [[ -d "$APP/Contents/Developer" ]] || continue
  CANDIDATE_VERSION="$(version_of "$APP/Contents/Developer")"
  [[ -n "$CANDIDATE_VERSION" ]] || continue
  [[ "${CANDIDATE_VERSION%%.*}" -ge "$REQUIRED_MAJOR" ]] || continue
  if [[ -z "$BEST_VERSION" || "$(printf '%s\n%s\n' "$BEST_VERSION" "$CANDIDATE_VERSION" | sort -V | tail -1)" == "$CANDIDATE_VERSION" ]]; then
    BEST_APP="$APP"
    BEST_VERSION="$CANDIDATE_VERSION"
  fi
done

if [[ -z "$BEST_APP" ]]; then
  echo "::error::No installed Xcode >= $REQUIRED_MAJOR was found in /Applications." >&2
  exit 1
fi

sudo xcode-select --switch "$BEST_APP/Contents/Developer"
echo "Selected $BEST_APP (Xcode $BEST_VERSION)"
