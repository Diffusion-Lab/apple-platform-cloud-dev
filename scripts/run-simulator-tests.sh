#!/usr/bin/env bash
# End-to-end simulator pipeline for the FocusGarden example:
#   discover -> boot -> build-for-testing -> install -> launch -> screenshot
#   -> UI tests -> collect logs -> export attachments -> shut down.
#
# Environment overrides:
#   APP_DIR            Path to the XcodeGen project directory
#   DEVICE_NAME        Simulator device name to prefer (default: "iPhone 17")
#   SIM_UDID_OVERRIDE  Use a specific simulator UDID instead of discovering one
#   ARTIFACTS_DIR      Directory for logs, screenshots and result bundles
#   DERIVED_DATA       DerivedData directory
#   SKIP_UI_TESTS      Set to 1 to skip the XCUITest run
#
# Must run on macOS with Xcode 27+ (e.g. GitHub-hosted `xcode-27`).
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SCRIPTS_DIR="$REPO_ROOT/scripts"

APP_DIR="${APP_DIR:-$REPO_ROOT/examples/minimal-swift-project/FocusGarden}"
case "$APP_DIR" in /*) ;; *) APP_DIR="$REPO_ROOT/$APP_DIR" ;; esac

ARTIFACTS_DIR="${ARTIFACTS_DIR:-$REPO_ROOT/artifacts}"
case "$ARTIFACTS_DIR" in /*) ;; *) ARTIFACTS_DIR="$REPO_ROOT/$ARTIFACTS_DIR" ;; esac

DERIVED_DATA="${DERIVED_DATA:-$REPO_ROOT/.build/DerivedData}"
case "$DERIVED_DATA" in /*) ;; *) DERIVED_DATA="$REPO_ROOT/$DERIVED_DATA" ;; esac

PROJECT="${PROJECT:-FocusGarden.xcodeproj}"
SCHEME="${SCHEME:-FocusGarden}"
BUNDLE_ID="${BUNDLE_ID:-com.spaxedev.FocusGarden}"
DEVICE_NAME="${DEVICE_NAME:-iPhone 17}"
UI_TEST_BUNDLE="${UI_TEST_BUNDLE:-FocusGardenUITests}"
SKIP_UI_TESTS="${SKIP_UI_TESTS:-0}"

SCREENSHOT_DIR="$ARTIFACTS_DIR/screenshots"
LOG_DIR="$ARTIFACTS_DIR/logs"
RESULT_DIR="$ARTIFACTS_DIR/result-bundles"
BUILD_RESULT="$RESULT_DIR/build.xcresult"
UI_RESULT="$RESULT_DIR/ui-tests.xcresult"

SIM_UDID=""
SIM_BOOTED=0

log() { printf '\n[%s] %s\n' "$(date -u +%H:%M:%S)" "$*"; }

cleanup() {
  if [[ "$SIM_BOOTED" == "1" && -n "$SIM_UDID" ]]; then
    log "Shutting down simulator $SIM_UDID"
    xcrun simctl shutdown "$SIM_UDID" >/dev/null 2>&1 || true
  fi
}
trap cleanup EXIT

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "run-simulator-tests.sh must run on macOS (current: $(uname -s))" >&2
  exit 1
fi

mkdir -p "$SCREENSHOT_DIR" "$LOG_DIR" "$RESULT_DIR"
rm -rf "$BUILD_RESULT" "$UI_RESULT" "$SCREENSHOT_DIR/xcattachments"
mkdir -p "$SCREENSHOT_DIR/xcattachments"

cd "$APP_DIR"

# ---------------------------------------------------------------------------
# 1. Discover and boot a simulator
# ---------------------------------------------------------------------------
SIM_UDID="${SIM_UDID_OVERRIDE:-}"
if [[ -z "$SIM_UDID" ]]; then
  SIM_UDID="$(bash "$SCRIPTS_DIR/list-simulators.sh" --pick "$DEVICE_NAME")"
fi
[[ -n "$SIM_UDID" ]] || { echo "No simulator UDID available for '$DEVICE_NAME'." >&2; exit 1; }

log "Using simulator $SIM_UDID ($DEVICE_NAME)"
xcrun simctl boot "$SIM_UDID" >"$LOG_DIR/simctl-boot.log" 2>&1 || {
  if ! grep -q "Booted" "$LOG_DIR/simctl-boot.log"; then
    cat "$LOG_DIR/simctl-boot.log" >&2
  fi
}
SIM_BOOTED=1
xcrun simctl bootstatus "$SIM_UDID" -b >"$LOG_DIR/simctl-bootstatus.log" 2>&1

# ---------------------------------------------------------------------------
# 2. Build the app and test bundles once
# ---------------------------------------------------------------------------
log "xcodebuild build-for-testing"
set +e
xcodebuild build-for-testing \
  -project "$PROJECT" \
  -scheme "$SCHEME" \
  -configuration Debug \
  -destination "platform=iOS Simulator,id=$SIM_UDID" \
  -derivedDataPath "$DERIVED_DATA" \
  -resultBundlePath "$BUILD_RESULT" \
  CODE_SIGNING_ALLOWED=NO \
  > >(tee "$LOG_DIR/build.log") 2> >(tee "$LOG_DIR/build.err" >&2)
BUILD_STATUS=$?
set -e
if [[ "$BUILD_STATUS" -ne 0 ]]; then
  echo "Build failed with exit code $BUILD_STATUS. See $LOG_DIR/build.log and build.err." >&2
  exit "$BUILD_STATUS"
fi

XCTESTRUN="$(find "$DERIVED_DATA/Build/Products" -maxdepth 1 -name '*.xctestrun' -print -quit)"
APP_PATH="$(find "$DERIVED_DATA/Build/Products" -maxdepth 2 -type d -name "$SCHEME.app" -print -quit)"
[[ -n "$XCTESTRUN" ]] || { echo "No .xctestrun produced under $DERIVED_DATA/Build/Products" >&2; exit 1; }
[[ -n "$APP_PATH" ]] || { echo "No $SCHEME.app produced under $DERIVED_DATA/Build/Products" >&2; exit 1; }
echo "xctestrun: $XCTESTRUN"
echo "app bundle: $APP_PATH"
echo "$APP_PATH" > "$ARTIFACTS_DIR/app_path.txt"

# ---------------------------------------------------------------------------
# 3. Install, launch and capture a host-side screenshot (no UI test needed)
# ---------------------------------------------------------------------------
log "Installing and launching $BUNDLE_ID"
xcrun simctl install "$SIM_UDID" "$APP_PATH"
open -a Simulator --args -CurrentDeviceUDID "$SIM_UDID" > "$LOG_DIR/open-simulator.log" 2>&1 || true
sleep 3

RECORD_PID=""
if [[ "${RECORD_VIDEO:-1}" == "1" ]]; then
  log "Recording simulator video to $SCREENSHOT_DIR/simctl-home.mp4"
  xcrun simctl io "$SIM_UDID" recordVideo --codec h264 --force "$SCREENSHOT_DIR/simctl-home.mp4" \
    > "$LOG_DIR/simctl-record.log" 2>&1 &
  RECORD_PID=$!
  sleep 3
fi

xcrun simctl launch "$SIM_UDID" "$BUNDLE_ID" > "$LOG_DIR/simctl-launch.log" 2>&1
sleep 3
xcrun simctl io "$SIM_UDID" screenshot "$SCREENSHOT_DIR/simctl-home.png" > "$LOG_DIR/simctl-screenshot.log" 2>&1
sleep 2
xcrun simctl terminate "$SIM_UDID" "$BUNDLE_ID" >/dev/null 2>&1 || true

if [[ -n "$RECORD_PID" ]]; then
  kill -INT "$RECORD_PID" 2>/dev/null || true
  for _ in 1 2 3 4 5; do
    kill -0 "$RECORD_PID" 2>/dev/null || break
    sleep 1
  done
  if kill -0 "$RECORD_PID" 2>/dev/null; then
    kill -TERM "$RECORD_PID" 2>/dev/null || true
  fi
  wait "$RECORD_PID" 2>/dev/null || true
  ls -lh "$SCREENSHOT_DIR/simctl-home.mp4" 2>/dev/null || echo "Video was not produced; see $LOG_DIR/simctl-record.log"
fi

TEST_STATUS=0
if [[ "$SKIP_UI_TESTS" != "1" ]]; then
  # -------------------------------------------------------------------------
  # 4. Run the UI test bundle (navigation, screenshots, accessibility audit)
  # -------------------------------------------------------------------------
  log "xcodebuild test-without-building -only-testing:$UI_TEST_BUNDLE"
  # Some CoreSimulator services only start after Simulator.app has launched once.
  open -a Simulator --args -CurrentDeviceUDID "$SIM_UDID" > "$LOG_DIR/open-simulator.log" 2>&1 || true
  sleep 5
  set +e
  xcodebuild test-without-building \
    -xctestrun "$XCTESTRUN" \
    -destination "platform=iOS Simulator,id=$SIM_UDID" \
    -destination-timeout 30 \
    -test-timeouts-enabled YES \
    -default-test-execution-time-allowance 120 \
    -maximum-test-execution-time-allowance 180 \
    -resultBundlePath "$UI_RESULT" \
    -only-testing:"$UI_TEST_BUNDLE" \
    > >(tee "$LOG_DIR/ui-tests.log") 2> >(tee "$LOG_DIR/ui-tests.err" >&2)
  TEST_STATUS=$?
  set -e
  echo "UI test exit code: $TEST_STATUS"
fi

# ---------------------------------------------------------------------------
# 5. Collect simulator logs and export screenshot attachments
# ---------------------------------------------------------------------------
log "Collecting simulator logs"
xcrun simctl spawn "$SIM_UDID" log show --last 8m --style compact \
  --predicate 'process == "FocusGarden" OR process == "FocusGardenUITests-Runner"' \
  > "$LOG_DIR/simulator-app.log" 2> "$LOG_DIR/simulator-app.err" || true

# Full simulator .logarchive collection is slow; opt in when needed.
if [[ "${COLLECT_LOGARCHIVE:-0}" == "1" ]]; then
  xcrun simctl spawn "$SIM_UDID" log collect --last 5m \
    --output "$LOG_DIR/simulator.logarchive" \
    > "$LOG_DIR/log-collect.log" 2>&1 || true
fi

if [[ -d "$UI_RESULT" ]]; then
  log "Exporting attachments from $UI_RESULT"
  xcrun xcresulttool export attachments \
    --path "$UI_RESULT" \
    --output-path "$SCREENSHOT_DIR/xcattachments" \
    > "$LOG_DIR/xcresult-export.log" 2>&1 || echo "Attachment export failed; inspect $LOG_DIR/xcresult-export.log"
fi

# Generate a static gallery if the exporter produced a manifest.
if [[ -f "$SCREENSHOT_DIR/xcattachments/manifest.json" ]]; then
  python3 "$SCRIPTS_DIR/build-gallery.py" \
    --attachments "$SCREENSHOT_DIR/xcattachments" \
    --output "$SCREENSHOT_DIR/gallery" \
    --html "$ARTIFACTS_DIR/gallery.html" || true
fi

# A compact summary for the workflow run page.
if [[ -n "${GITHUB_STEP_SUMMARY:-}" ]]; then
  {
    echo "### Simulator test summary"
    echo
    echo "- Simulator: \`$DEVICE_NAME\` (\`$SIM_UDID\`)"
    echo "- UI tests: **$([[ "$TEST_STATUS" -eq 0 ]] && echo passed || echo failed)** (exit $TEST_STATUS)"
    echo "- Screenshots: $(find "$SCREENSHOT_DIR" -type f \( -name '*.png' -o -name '*.jpg' \) | wc -l | tr -d ' ') image(s) collected"
    echo "- Artifacts: download the workflow artifact to browse \`gallery.html\`"
  } >> "$GITHUB_STEP_SUMMARY"
fi

exit "$TEST_STATUS"
