#!/usr/bin/env bash
# Validate a Swift Student Challenge 2027 submission ZIP against the published
# technical requirements that can be checked mechanically.
#
# Usage:
#   validate-submission.sh --zip path/to/submission.zip [--app path/to/App.app]
#                          [--max-mb 500] [--report path/to/manifest.txt]
#                          [--skip-offline-scan]
#
# Exit status: 0 if every hard check passes, 1 otherwise. Warnings do not fail.
#
# Hard checks:
#   * ZIP is intact and <= 500 MB
#   * no absolute paths, path traversal, __MACOSX, .git, xcuserdata, DerivedData,
#     .build, .xcresult, .DS_Store
#   * contains an .xcodeproj with a project.pbxproj or a .swiftpm app playground
#   * contains at least one Swift source file
#   * no remote Swift package references (judging is offline; use local packages)
#   * no obvious networking APIs or http(s) literals in Swift sources (unless skipped)
# Optional --app checks:
#   * Info.plist lints, executable is a Mach-O binary, bundle metadata is readable
set -euo pipefail

ZIP_PATH=""
APP_PATH=""
MAX_MB=500
REPORT_PATH=""
ENFORCE_OFFLINE=1

while [[ $# -gt 0 ]]; do
  case "$1" in
    --zip) ZIP_PATH="${2:?--zip needs a path}"; shift 2 ;;
    --app) APP_PATH="${2:?--app needs a path}"; shift 2 ;;
    --max-mb) MAX_MB="${2:?--max-mb needs a number}"; shift 2 ;;
    --report) REPORT_PATH="${2:?--report needs a path}"; shift 2 ;;
    --skip-offline-scan) ENFORCE_OFFLINE=0; shift ;;
    -h|--help) sed -n '2,28p' "$0"; exit 0 ;;
    *) echo "Unknown argument: $1" >&2; exit 2 ;;
  esac
done

[[ -n "$ZIP_PATH" ]] || { echo "Usage: validate-submission.sh --zip path/to/submission.zip [--app path/to/App.app]" >&2; exit 2; }
[[ -f "$ZIP_PATH" ]] || { echo "ZIP not found: $ZIP_PATH" >&2; exit 1; }

FAILURES=()
WARNINGS=()
PASSES=()

pass() { PASSES+=("$1"); echo "  PASS  $1"; }
fail() { FAILURES+=("$1"); echo "  FAIL  $1"; }
warn() { WARNINGS+=("$1"); echo "  WARN  $1"; }

file_size_bytes() {
  if stat -f%z "$1" >/dev/null 2>&1; then
    stat -f%z "$1"
  else
    stat -c%s "$1"
  fi
}

sha256_of() {
  if command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "$1" | awk '{print $1}'
  elif command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | awk '{print $1}'
  else
    echo "unavailable"
  fi
}

WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/ssc-submit.XXXXXX")"
trap 'rm -rf "$WORK_DIR"' EXIT
EXTRACT_DIR="$WORK_DIR/extracted"
mkdir -p "$EXTRACT_DIR"

echo "== Swift Student Challenge 2027 submission validation =="
echo "ZIP: $ZIP_PATH"

# ---------------------------------------------------------------------------
# Size and archive integrity
# ---------------------------------------------------------------------------
ZIP_BYTES="$(file_size_bytes "$ZIP_PATH")"
ZIP_SHA256="$(sha256_of "$ZIP_PATH")"
MAX_BYTES=$(( MAX_MB * 1024 * 1024 ))
ZIP_MB="$(awk -v b="$ZIP_BYTES" 'BEGIN { printf "%.2f", b / 1048576 }')"
if (( ZIP_BYTES <= MAX_BYTES )); then
  pass "ZIP size is ${ZIP_MB} MB (limit ${MAX_MB} MB)"
else
  fail "ZIP size is ${ZIP_MB} MB, over the ${MAX_MB} MB limit"
fi

if unzip -tq "$ZIP_PATH" > "$WORK_DIR/integrity.log" 2>&1; then
  pass "ZIP passes unzip integrity test"
else
  fail "ZIP is corrupt or unreadable (see unzip -t output)"
  sed -n '1,10p' "$WORK_DIR/integrity.log" || true
fi

# ---------------------------------------------------------------------------
# Entry names, packaging hygiene
# ---------------------------------------------------------------------------
unzip -Z1 "$ZIP_PATH" > "$WORK_DIR/entries.txt" 2>/dev/null || true
ENTRY_COUNT="$(wc -l < "$WORK_DIR/entries.txt" | tr -d ' ')"
if (( ENTRY_COUNT > 0 )); then
  pass "ZIP contains $ENTRY_COUNT entries"
else
  fail "ZIP has no readable file entries"
fi

if grep -Eq '(^/|(^|/)\.\.(/|$))' "$WORK_DIR/entries.txt"; then
  fail "ZIP contains absolute paths or '..' path traversal entries"
else
  pass "No absolute or path-traversal entries"
fi

check_forbidden() {
  local label="$1" pattern="$2"
  if grep -Eq "$pattern" "$WORK_DIR/entries.txt"; then
    fail "ZIP contains forbidden content: $label"
  else
    pass "No $label in ZIP"
  fi
}
check_forbidden "__MACOSX metadata" '(^|/)__MACOSX(/|$)'
check_forbidden "git metadata" '(^|/)\.git(/|$)'
check_forbidden "xcuserdata" '(^|/)xcuserdata(/|$)'
check_forbidden "DerivedData" '(^|/)DerivedData(/|$)'
check_forbidden ".build directory" '(^|/)\.build(/|$)'
check_forbidden ".xcresult bundles" '\.xcresult(/|$)'
check_forbidden ".DS_Store files" '(^|/)\.DS_Store$'

# ---------------------------------------------------------------------------
# Extract and inspect content
# ---------------------------------------------------------------------------
if ! unzip -q "$ZIP_PATH" -d "$EXTRACT_DIR" 2> "$WORK_DIR/extract.err"; then
  fail "Could not extract ZIP: $(head -1 "$WORK_DIR/extract.err")"
fi

XCODEPROJ="$(find "$EXTRACT_DIR" -type d -name '*.xcodeproj' -print -quit 2>/dev/null || true)"
SWIFTPM_APP="$(find "$EXTRACT_DIR" -type d -name '*.swiftpm' -print -quit 2>/dev/null || true)"

if [[ -n "$XCODEPROJ" && -f "$XCODEPROJ/project.pbxproj" ]]; then
  pass "Contains an Xcode app project: ${XCODEPROJ#"$EXTRACT_DIR"/}"
elif [[ -n "$XCODEPROJ" ]]; then
  fail "Found .xcodeproj without project.pbxproj"
fi

if [[ -n "$SWIFTPM_APP" && -f "$SWIFTPM_APP/Package.swift" ]]; then
  pass "Contains an app playground (.swiftpm): ${SWIFTPM_APP#"$EXTRACT_DIR"/}"
elif [[ -n "$SWIFTPM_APP" ]]; then
  warn "Found .swiftpm without Package.swift at its root; verify this is a Swift Playgrounds app playground"
fi

if [[ -z "$XCODEPROJ" && -z "$SWIFTPM_APP" ]]; then
  fail "No .xcodeproj or .swiftpm app playground found. Command-line tools and bare packages are not eligible."
fi

SWIFT_COUNT="$(find "$EXTRACT_DIR" -type f -name '*.swift' | wc -l | tr -d ' ')"
if (( SWIFT_COUNT > 0 )); then
  pass "Contains $SWIFT_COUNT Swift source file(s)"
else
  fail "No Swift source files found"
fi

if [[ -n "$XCODEPROJ" ]]; then
  SCHEME_COUNT="$(find "$XCODEPROJ" -type f -name '*.xcscheme' | wc -l | tr -d ' ')"
  if (( SCHEME_COUNT > 0 )); then
    pass "Xcode project has $SCHEME_COUNT shared scheme(s)"
  else
    warn "No shared .xcscheme found; Xcode may auto-create one, but a shared scheme is safer for judges and CI"
  fi
fi

# ---------------------------------------------------------------------------
# Remote package dependencies (offline judging)
# ---------------------------------------------------------------------------
REMOTE_PACKAGE_HITS="$(grep -RIl --include='project.pbxproj' 'XCRemoteSwiftPackageReference' "$EXTRACT_DIR" 2>/dev/null || true)"
REMOTE_RESOLVED_HITS="$(grep -RIl --include='Package.resolved' '"kind"[[:space:]]*:[[:space:]]*"remoteSourceControl"' "$EXTRACT_DIR" 2>/dev/null || true)"
if [[ -z "$REMOTE_PACKAGE_HITS" && -z "$REMOTE_RESOLVED_HITS" ]]; then
  pass "No remote Swift package dependencies referenced (local packages only)"
else
  fail "Remote Swift package dependency found. Submissions are judged offline; vendor or replace remote packages."
  [[ -n "$REMOTE_PACKAGE_HITS" ]] && echo "        $REMOTE_PACKAGE_HITS"
  [[ -n "$REMOTE_RESOLVED_HITS" ]] && echo "        $REMOTE_RESOLVED_HITS"
fi

# ---------------------------------------------------------------------------
# Offline scan of Swift sources
# ---------------------------------------------------------------------------
if [[ "$ENFORCE_OFFLINE" == "1" ]]; then
  if command -v python3 >/dev/null 2>&1; then
    python3 - "$EXTRACT_DIR" > "$WORK_DIR/offline-scan.txt" <<'PY'
import pathlib
import re
import sys

root = pathlib.Path(sys.argv[1])
patterns = [
    (re.compile(r"\bURLSession\b"), "URLSession"),
    (re.compile(r"\bNSURLSession\b"), "NSURLSession"),
    (re.compile(r"\bNWConnection\b"), "NWConnection"),
    (re.compile(r"\bimport\s+Network\b"), "import Network"),
    (re.compile(r"\bCFSocket\b"), "CFSocket"),
    (re.compile(r"https?://"), "http(s) URL literal"),
]

def strip_comments(text: str) -> str:
    text = re.sub(r"/\*.*?\*/", " ", text, flags=re.S)
    text = re.sub(r"//[^\n]*", " ", text)
    return text

hits = []
for path in sorted(root.rglob("*.swift")):
    try:
        text = path.read_text(encoding="utf-8", errors="ignore")
    except OSError:
        continue
    cleaned = strip_comments(text)
    for number, line in enumerate(cleaned.splitlines(), start=1):
        for pattern, label in patterns:
            if pattern.search(line):
                hits.append(f"{path.relative_to(root)}:{number}: {label}")

for hit in hits:
    print(hit)
PY
    if [[ -s "$WORK_DIR/offline-scan.txt" ]]; then
      fail "Possible network use found in Swift sources; the app is judged offline:"
      sed -n '1,20p' "$WORK_DIR/offline-scan.txt" | sed 's/^/        /'
    else
      pass "No URLSession/Network/http(s) usage found in Swift sources"
    fi
  else
    warn "python3 not available; skipped the offline API scan"
  fi
else
  warn "Offline API scan skipped by request"
fi

# ---------------------------------------------------------------------------
# Optional built app bundle checks
# ---------------------------------------------------------------------------
APP_SUMMARY="(no --app supplied)"
if [[ -n "$APP_PATH" ]]; then
  if [[ ! -d "$APP_PATH" ]]; then
    fail "App bundle not found: $APP_PATH"
  else
    APP_SUMMARY="$APP_PATH"
    INFO_PLIST="$APP_PATH/Info.plist"
    if [[ -f "$INFO_PLIST" ]]; then
      if command -v plutil >/dev/null 2>&1; then
        if plutil -lint "$INFO_PLIST" >/dev/null 2>&1; then
          pass "App Info.plist passes plutil -lint"
        else
          fail "App Info.plist fails plutil -lint"
        fi
        BUNDLE_ID="$(plutil -extract CFBundleIdentifier raw -o - "$INFO_PLIST" 2>/dev/null || echo unknown)"
        EXECUTABLE="$(plutil -extract CFBundleExecutable raw -o - "$INFO_PLIST" 2>/dev/null || echo unknown)"
        MIN_OS="$(plutil -extract MinimumOSVersion raw -o - "$INFO_PLIST" 2>/dev/null || echo unknown)"
        APP_SUMMARY="bundle=$BUNDLE_ID executable=$EXECUTABLE minimumOS=$MIN_OS"
        echo "  INFO  App bundle: $APP_SUMMARY"
      else
        warn "plutil not available; skipped Info.plist validation"
      fi
    else
      fail "App bundle has no Info.plist"
    fi

    EXEC_PATH="$APP_PATH/$(plutil -extract CFBundleExecutable raw -o - "$INFO_PLIST" 2>/dev/null || echo '')"
    if [[ -f "$EXEC_PATH" ]]; then
      if file "$EXEC_PATH" | grep -q 'Mach-O'; then
        pass "App executable is a Mach-O binary"
      else
        fail "App executable is not a Mach-O binary: $(file "$EXEC_PATH")"
      fi
      if command -v lipo >/dev/null 2>&1; then
        echo "  INFO  Architectures: $(lipo -archs "$EXEC_PATH" 2>/dev/null || echo unknown)"
      fi
    else
      warn "Could not locate the app executable inside the bundle"
    fi
  fi
fi

# ---------------------------------------------------------------------------
# Report
# ---------------------------------------------------------------------------
TOP_LEVEL="$( (cd "$EXTRACT_DIR" && find . -mindepth 1 -maxdepth 1 -print | sed 's|^\./||' | sort | head -20) | tr '\n' ' ' )"
STATUS="PASS"
if (( ${#FAILURES[@]} > 0 )); then
  STATUS="FAIL"
fi

{
  echo "Swift Student Challenge 2027 submission validation"
  echo "Verdict: $STATUS"
  echo "ZIP: $ZIP_PATH"
  echo "Size: $ZIP_BYTES bytes (${ZIP_MB} MB)"
  echo "SHA-256: $ZIP_SHA256"
  echo "Entries: $ENTRY_COUNT"
  echo "Top-level content: $TOP_LEVEL"
  echo "App: $APP_SUMMARY"
  echo "Passed checks: ${#PASSES[@]}"
  echo "Warnings: ${#WARNINGS[@]}"
  echo "Failures: ${#FAILURES[@]}"
  for item in "${WARNINGS[@]:-}"; do [[ -n "$item" ]] && echo "WARN: $item"; done
  for item in "${FAILURES[@]:-}"; do [[ -n "$item" ]] && echo "FAIL: $item"; done
} > "$WORK_DIR/report.txt"

if [[ -n "$REPORT_PATH" ]]; then
  mkdir -p "$(dirname "$REPORT_PATH")"
  cp "$WORK_DIR/report.txt" "$REPORT_PATH"
fi
cat "$WORK_DIR/report.txt"
echo "== Validation $STATUS =="

[[ "$STATUS" == "PASS" ]]
