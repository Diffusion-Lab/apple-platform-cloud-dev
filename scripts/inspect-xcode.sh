#!/usr/bin/env bash
# Verify that the active Xcode satisfies the Swift Student Challenge 2027 floor
# (Xcode 27 or later) and show the installed SDKs and simulator runtimes.
set -euo pipefail

REQUIRE_XCODE_MAJOR="${REQUIRE_XCODE_MAJOR:-27}"

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "inspect-xcode.sh must run on macOS (current: $(uname -s))" >&2
  exit 1
fi

echo "== Installed Xcode bundles =="
ls -d /Applications/Xcode*.app 2>/dev/null || true
echo "Active developer directory: $(xcode-select -p)"

VERSION_OUTPUT="$(xcodebuild -version)"
echo "$VERSION_OUTPUT"
XCODE_VERSION="$(printf '%s\n' "$VERSION_OUTPUT" | awk '/^Xcode / { print $2; exit }')"
BUILD_VERSION="$(printf '%s\n' "$VERSION_OUTPUT" | awk '/^Build version/ { print $3; exit }')"
XCODE_MAJOR="${XCODE_VERSION%%.*}"

if [[ -z "$XCODE_VERSION" || -z "$XCODE_MAJOR" ]]; then
  echo "::error::Could not parse xcodebuild -version output." >&2
  exit 1
fi

if (( XCODE_MAJOR < REQUIRE_XCODE_MAJOR )); then
  echo "::error::Active Xcode is $XCODE_VERSION; Swift Student Challenge 2027 requires Xcode $REQUIRE_XCODE_MAJOR or later." >&2
  exit 1
fi

echo "Active Xcode $XCODE_VERSION ($BUILD_VERSION) satisfies Xcode >= $REQUIRE_XCODE_MAJOR."

echo
echo "== Installed SDKs =="
xcodebuild -showsdks

echo
echo "== iPhone Simulator SDK version =="
xcrun --sdk iphonesimulator --show-sdk-version

echo
echo "== Swift =="
swift --version

echo
echo "== Installed simulator runtimes =="
xcrun simctl list runtimes

if [[ -n "${GITHUB_STEP_SUMMARY:-}" ]]; then
  {
    echo "### Xcode verification"
    echo
    echo "- Xcode: **$XCODE_VERSION** (build $BUILD_VERSION) at \`$(xcode-select -p)\`"
    echo "- iPhone Simulator SDK: \`$(xcrun --sdk iphonesimulator --show-sdk-version)\`"
    echo "- Requirement: Xcode >= $REQUIRE_XCODE_MAJOR — **passed**"
  } >> "$GITHUB_STEP_SUMMARY"
fi
