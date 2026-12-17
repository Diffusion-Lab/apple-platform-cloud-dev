#!/usr/bin/env bash
# Report the hardware and preinstalled Apple toolchain on the current macOS runner.
# Safe to run locally on a Mac and on ephemeral CI runners. Read-only.
set -euo pipefail

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "inspect-macos-runner.sh must run on macOS (current: $(uname -s))" >&2
  exit 1
fi

echo "== Host =="
sw_vers
uname -a
echo "arch: $(uname -m)"
echo "model: $(sysctl -n hw.model 2>/dev/null || echo unknown)"
echo "cpu: $(sysctl -n machdep.cpu.brand_string 2>/dev/null || echo unknown)"
echo "cores: $(sysctl -n hw.ncpu 2>/dev/null || echo unknown)"
echo "memory_bytes: $(sysctl -n hw.memsize 2>/dev/null || echo unknown)"
df -h / | awk 'NR==2 { print "root_disk: " $2 " total, " $4 " available" }'

echo
echo "== Xcode =="
xcode-select -p 2>&1 || true
xcodebuild -version 2>&1 || true
echo "Installed bundles:"
ls -d /Applications/Xcode*.app 2>/dev/null || true
echo "Swift:"
swift --version 2>&1 || true
echo "xcodegen: $(command -v xcodegen >/dev/null && xcodegen --version || echo 'not preinstalled')"
echo "xcbeautify: $(command -v xcbeautify >/dev/null && xcbeautify --version || echo 'not preinstalled')"
echo "Homebrew: $(command -v brew >/dev/null && brew --version | head -1 || echo 'not found')"

echo
echo "== Simulator runtimes =="
xcrun simctl list runtimes 2>&1 || true

echo
echo "== Runner metadata =="
echo "ImageOS=${ImageOS:-unknown}"
echo "ImageVersion=${ImageVersion:-unknown}"
echo "RUNNER_OS=${RUNNER_OS:-unknown}"
echo "RUNNER_ARCH=${RUNNER_ARCH:-unknown}"
echo "GITHUB_RUNNER_NAME=${GITHUB_RUNNER_NAME:-unknown}"
