# Simulator test workflow example

Canonical file:
[`.github/workflows/simulator-tests.yml`](../../.github/workflows/simulator-tests.yml)
(copy: [`workflows/simulator-tests.yml`](../../workflows/simulator-tests.yml)).
Implementation: [`scripts/run-simulator-tests.sh`](../../scripts/run-simulator-tests.sh),
[`scripts/list-simulators.sh`](../../scripts/list-simulators.sh).

## Pipeline

```
discover UDID (newest iOS runtime, exact device name preferred)
  → simctl boot + bootstatus -b
  → xcodebuild build-for-testing (one build: app + unit + UI test bundles)
  → simctl install .app
  → start simctl io recordVideo (H.264) → simctl launch com.spaxedev.FocusGarden
  → sleep 3 → simctl io screenshot  (host-side evidence) → sleep 2
  → simctl terminate → stop recording (SIGINT) → screenshots/simctl-home.mp4
  → open -a Simulator (starts UI-test services) → xcodebuild test-without-building
       -only-testing:FocusGardenUITests
       -destination-timeout 30 -test-timeouts-enabled YES
       -default-test-execution-time-allowance 120 -maximum-test-execution-time-allowance 180
  → simctl spawn log show --last 8m --predicate 'process == "FocusGarden" OR ...'
  → xcresulttool export attachments
  → build-gallery.py (curated PNGs + XCUITest screen-recording MP4 + gallery.html)
  → summary → exit trap: simctl shutdown
```

`-test-timeouts-enabled` prevents a hung UI test from consuming the full job
timeout (45 min). Optional `COLLECT_LOGARCHIVE=1` adds a full simulator
`.logarchive` (slow; off in the workflow).

## Running it

Manual dispatch:

```bash
gh workflow run simulator-tests.yml \
  --repo spaxe-dev/apple-platform-cloud-dev --ref main \
  -f device_name='iPhone 17' -f skip_ui_tests=0 -f run_ipad_matrix=false
```

- `device_name` — passed as `DEVICE_NAME` to the script (default `iPhone 17`).
- `skip_ui_tests=1` — boot/build/install/launch/screenshot/logs only.
- `run_ipad_matrix=true` — adds one optional job on `iPad Pro 11-inch (M5)`.

It also triggers on pull requests that touch
`examples/minimal-swift-project/**`, `scripts/**` or the workflow file.

## Tests in the UI bundle

| Test | Checks | Evidence |
| --- | --- | --- |
| `testFocusFlowNavigationAndScreenshots` | Launch, start 2-second fast session (`-uiTesting`), wait for bloom notice, open Garden, assert `1 bloom`; attachments `01-home-idle`, `02-home-bloom-earned`, `03-garden-one-bloom` | PNGs, `.xcresult`, XCUITest screen recording |
| `testAccessibilityAudit` | `try app.performAccessibilityAudit()` on Home and Garden with no suppressions | `.xcresult`; on failure XCTest adds App/Element screenshots, a "Complete Issue Description" text attachment and a failure screen recording |

## Artifacts (`simulator-artifacts-0` or `simulator-artifacts-ipad`)

```
artifacts/simulator/
  gallery.html                     ← download and open in a browser
  screenshots/
    simctl-home.png                ← host-side screenshot
    simctl-home.mp4                ← explicit simctl recordVideo clip
    gallery/00-simctl-home.png
    gallery/01-home-idle.png …     ← curated named XCTest attachments
    gallery/videos/00-simctl-home.mp4
    xcattachments/                 ← raw export (includes failure diagnostics)
  logs/ build.log, build.err, ui-tests.log, ui-tests.err, simulator-app.log,
        open-simulator.log, xcresult-export.log, simctl-*.log
  result-bundles/ build.xcresult, ui-tests.xcresult
  app_path.txt
```

## Timing reality (GitHub-hosted macOS)

Cold CoreSimulator boot and install/launch are slow on the 3-core M1 runner:
expect **~10–15 minutes for the whole simulator job**, dominated by boot
(≈2–3 min), build (≈2–4 min), install/launch (~45 s each on `macos-latest`;
faster on `xcode-27` observed) and UI tests (~2 min). All of it is ₹0 on a
public repo. Use `skip_ui_tests=1` for a quick screenshot-only check and keep
the iPad matrix manual.

## Common failures and fixes

- **"Text clipped" audit failure**: real diagnostic. Examine
  `screenshots/xcattachments/*Element-Screenshot*.png` and
  `*Complete Issue Description*.txt`. Fix layout (flexible text, no fixed
  frames around growing text). Only suppress a specific false positive with a
  commented handler, never the whole audit.
- **UI test hangs**: check `logs/ui-tests.log`; per-test timeout (180 s) ends
  the test with a failure instead of hanging the job.
- **Simulator not found**: `bash scripts/list-simulators.sh` prints available
  devices on the runner; pick one from that list via `device_name`.
- **Screenshot export missing**: inspect `logs/xcresult-export.log`; the
  host-side `simctl-home.png` is still produced independently.

## Cost

₹0 on public repositories (standard GitHub-hosted `xcode-27`). Each simulator
run would cost **20 free-credit minutes per minute** on Blacksmith; a 12-minute
run consumes 240 of the 3,000 monthly credit (1.6 runs per month's free
allowance).
