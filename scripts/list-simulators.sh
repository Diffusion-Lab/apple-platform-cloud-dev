#!/usr/bin/env bash
# List available iOS simulators, or pick a device UDID on the newest runtime.
#
# Usage:
#   list-simulators.sh                 # human-readable table
#   list-simulators.sh --json          # raw `simctl` JSON
#   list-simulators.sh --pick "iPhone 17"
#   SIM_RUNTIME_PREFIX="iOS-27-2" list-simulators.sh --pick "iPhone 17"
#
# --pick prefers an exact device-name match on the newest iOS runtime and
# falls back to a case-insensitive substring match.
set -euo pipefail

MODE="list"
PICK=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --json)
      MODE="json"
      shift
      ;;
    --pick)
      MODE="pick"
      [[ $# -ge 2 ]] || { echo "--pick needs a device name" >&2; exit 2; }
      PICK="$2"
      shift 2
      ;;
    -h|--help)
      sed -n '2,13p' "$0"
      exit 0
      ;;
    *)
      echo "Unknown argument: $1" >&2
      exit 2
      ;;
  esac
done

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "list-simulators.sh must run on macOS (current: $(uname -s))" >&2
  exit 1
fi

TMP_JSON="$(mktemp "${TMPDIR:-/tmp}/simulators.XXXXXX.json")"
trap 'rm -f "$TMP_JSON"' EXIT
xcrun simctl list devices available --json > "$TMP_JSON"

if [[ "$MODE" == "json" ]]; then
  cat "$TMP_JSON"
  exit 0
fi

python3 - "$TMP_JSON" "$MODE" "${PICK}" "${SIM_RUNTIME_PREFIX:-}" <<'PY'
import json
import os
import re
import sys

path, mode, pick_name, runtime_prefix = sys.argv[1:5]
with open(path, encoding="utf-8") as handle:
    devices_by_runtime = json.load(handle).get("devices", {})

rows = []
for runtime_identifier, devices in devices_by_runtime.items():
    match = re.search(r"iOS-(\d+)-(\d+)$", runtime_identifier)
    version = (int(match.group(1)), int(match.group(2))) if match else (0, 0)
    runtime_name = runtime_identifier.split(".")[-1]
    if runtime_prefix and runtime_prefix not in runtime_name:
        continue
    for device in devices:
        if not device.get("isAvailable", True):
            continue
        rows.append((version, runtime_name, device["name"], device["udid"], device.get("state", "unknown")))

rows.sort(key=lambda row: (row[0], row[1], row[2], row[3]), reverse=True)

if mode == "list":
    if not rows:
        print("No available iOS simulators found. Install a runtime with `xcodebuild -downloadPlatform iOS`.")
        sys.exit(0)
    width_runtime = max(len("Runtime"), *(len(row[1]) for row in rows))
    width_device = max(len("Device"), *(len(row[2]) for row in rows))
    print(f"{'Runtime':<{width_runtime}}  {'Device':<{width_device}}  {'State':<10}  UDID")
    for _, runtime_name, name, udid, state in rows:
        print(f"{runtime_name:<{width_runtime}}  {name:<{width_device}}  {state:<10}  {udid}")
    sys.exit(0)

exact = [row for row in rows if row[2] == pick_name]
partial = [row for row in rows if pick_name.lower() in row[2].lower()]
candidates = exact or partial
if not candidates:
    sys.stderr.write(f"No available iOS simulator matches '{pick_name}'.\n")
    names = sorted({row[2] for row in rows})
    sys.stderr.write("Available devices: " + ", ".join(names) + "\n")
    sys.exit(1)

version, runtime_name, name, udid, state = candidates[0]
sys.stderr.write(f"Selected {name} ({runtime_name}, currently {state}): {udid}\n")
print(udid)
PY
