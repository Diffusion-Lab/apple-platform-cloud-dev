# Testing matrix

**Snapshot:** 2026-12-17. Runtimes are estimates for the `xcode-27` standard
runner (Apple M1, 3 cores, 7 GB); macOS queue time and simulator cold boots
vary, so treat them as planning numbers, not SLAs. Actual verified runs are in
`reports/verification-log.md`.

**Measured on the final runs (xcode-27):** CI all three jobs 6m21s (Linux 47s,
Windows 2m04s, macOS build + unit tests 6m16s); simulator job 11m22s (UI tests
56.6s total); release validation 2m24s. Earlier `macos-latest` + Xcode 26.6
dev timings: Xcode build + unit tests 3m19s–5m11s; simulator probe 8m15s
without UI tests.

## 1. Testing pyramid

```
                    ┌────────────────────────────────────┐
   expensive, late  │ 8. Manual device / VoiceOver pass  │  human, optional
                    ├────────────────────────────────────┤
                    │ 7. Offline-clean rebuild + ZIP     │  macOS, release gate
                    │    validation (release-validation)│
                    ├────────────────────────────────────┤
                    │ 6. Accessibility audit + screenshots│ macOS simulator, PR
                    │    + screen recording + gallery    │
                    ├────────────────────────────────────┤
                    │ 5. Simulator UI flow / navigation  │  macOS simulator, PR
                    ├────────────────────────────────────┤
                    │ 4. Simulator app-host unit tests   │  macOS simulator, PR
                    ├────────────────────────────────────┤
                    │ 3. Xcode 27 build + diagnostics    │  macOS, every code change
                    ├────────────────────────────────────┤
   cheap, fast      │ 2. Swift core tests on Windows     │  local / free CI
                    │ 1. Swift core tests on Linux       │  free CI, seconds
                    └────────────────────────────────────┘
```

Layers 1–2 run without Apple SDKs; 3–7 are automated on public-repo standard
GitHub-hosted runners at ₹0; 8 cannot be automated faithfully without hardware.

## 2. Matrix

| # | Test | Where it runs | Required infrastructure | Automated? | Trigger | Est. runtime | Failure conditions | Artifacts produced |
| ---: | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | `FocusCoreTests` — 9 unit tests (timer state machine, pause/resume, clamping, bloom, Codable) on Linux | `ubuntu-latest` (GitHub-hosted, preinstalled Swift) | Swift toolchain | Yes | `ci.yml`: code PR/push to `main`, manual | ~15–40 s job (tests < 1 s) | Compile error, assertion failure, Swift version incompatibility | Job log; no artifact |
| 2 | Same 9 `FocusCoreTests` on **Windows** | `windows-latest` + `tryswift/setup-swift` (Swift 6.4.1, verified toolchain) | Windows runner, official Swift toolchain, MSVC (preinstalled on runner) | Yes | `ci.yml`: same as #1 | ~2–3 min job (toolchain download ~1 min, build ~35 s) | Compiler/test failure on Windows, action/toolchain signature check failure | Job log |
| 2b | Same `FocusCoreTests` locally on your Windows laptop | Developer machine | Swift for Windows + VS C++ workload (one-time install) | Manual command | Developer chooses | ~10–40 s after first build | Toolchain missing, compile/test failure | Terminal output |
| 3 | Xcode 27 build + compiler diagnostics | `xcode-27` macOS runner | Xcode 27.1, XcodeGen (brew), iOS Simulator SDK 27.1 | Yes | `ci.yml`: code PR/push, manual | ~2–4 min build step (plus macOS queue) | Package path wrong, Swift 6 compile error, Xcode < 27, missing scheme | `ci-macos-logs`: `logs/build.log`, `build.err`, `result-bundles/build.xcresult` |
| 4 | `GardenStoreTests` — 2 app-host unit tests (session completion + persistence, pause holds clock) | iOS 27.2 Simulator, iPhone 17, via `test-without-building -only-testing:FocusGardenTests` | Booted simulator (xcodebuild boots it), built `.xctestrun` | Yes | `ci.yml`: code PR/push, manual | ~1–3 min incl. simulator boot (tests ~3.8 s) | Timer/Task failure, persistence regression, simulator boot failure, test crash | `logs/unit-tests.log`, `unit-tests.xcresult` |
| 5 | `testFocusFlowNavigationAndScreenshots` — launch, wait for start button, tap, 2-second session completes, bloom notice, navigate to Garden, assert "1 bloom", capture 3 named screenshots | `xcode-27` simulator pipeline (`scripts/run-simulator-tests.sh`) | Xcode 27, booted iPhone 17 simulator, Simulator.app (opened for UI services) | Yes | `simulator-tests.yml`: PR on app/scripts, manual dispatch | UI test ~30 s; whole pipeline ~10–15 min (boot ~2–3 min, build ~2–4 min, install/launch ~1.5 min, logs ~0.5 min) | Element missing/renamed, launch crash, state not updated, timeout (per-test 120 s / 180 s max) | `screenshots/xcattachments`, named PNGs, automatic XCUITest screen recording `.mp4`, `logs/ui-tests.log`, `ui-tests.xcresult` |
| 6 | `testAccessibilityAudit` — `performAccessibilityAudit()` on Home and Garden | Same simulator pipeline | Xcode 27, simulator | Yes | Same as #5 | ~1–2 min (two audits; cold launch dominates) | Contrast, text clipped, hit region, Dynamic Type heuristics, element description issues | Failure screenshots + "Complete Issue Description" in `xcattachments`, `.xcresult`, logs |
| 7 | Host-side screenshot via `simctl` (independent of XCUITest) + gallery build | Same simulator pipeline (before UI tests) | Booted simulator, Python 3 (runner has it) | Yes | Same as #5 | ~15–20 s screenshot; gallery < 1 s | Install/launch failure, `simctl io` failure, missing manifest | `screenshots/simctl-home.png`, `screenshots/gallery/*`, `gallery.html`, plus `logs/simulator-app.log` |
| 7b | Curated gallery + video (filter auto failure diagnostics; include `Screen Recording …mp4`) | `/scripts/build-gallery.py` in simulator job | `xcresulttool export attachments`, Python 3 | Yes | Same as #5 | < 2 s | Missing/renamed manifest fields, no media | `gallery.html`, `screenshots/gallery/`, `screenshots/gallery/videos/` |
| 8 | iPad form-factor run (same UI tests + screenshots) | Second `xcode-27` job, `iPad Pro 11-inch (M5)` simulator | Extra concurrent macOS job | Yes, opt-in | `simulator-tests.yml` manual dispatch with `run_ipad_matrix=true` | ~10–15 min | Same as #5/#6; layout differs on iPad | `simulator-artifacts-ipad` |
| 8b | Large Dynamic Type pass | Simulator, launch argument `-UIPreferredContentSizeCategoryName UICTContentSizeCategoryAccessibilityXXXL` | Add a test variant/launch argument (documented in `research/simulator-testing.md`; not yet a separate job) | Partial / manual | Before UI freeze | ~10–15 min when added | Text clipping, layout overflow, truncated labels | Screenshots / audit results |
| 8c | Dark appearance pass | Simulator via `xcrun simctl ui <udid> appearance dark` | Add step/variant (documented; not yet a separate job) | Partial / manual | Before release | ~10–15 min when added | Contrast/legibility issues | Screenshots |
| 9 | `validate-submission.sh` — ZIP integrity, ≤ 500 MB, forbidden entries, `.xcodeproj`/SwiftPM format, shared scheme, no remote packages, offline API scan, Info.plist, Mach-O, architecture | `xcode-27` (or any macOS/Linux with bash + unzip + python3/plutil) | Built Release simulator app, ZIP, Python 3/plutil | Yes | `release-validation.yml`: app PR, tag `v*`, manual | Seconds after build | Over 500 MB, corrupt ZIP, junk entries, missing project, remote Swift package, `URLSession`/http literal, invalid plist, non-Mach-O executable | `validation-report.txt`, `SHA256SUMS.txt`, ZIP, built app, build logs |
| 10 | Offline-clean rebuild: unzip submission into fresh dir, `xcodebuild build-for-testing` with fresh DerivedData and `-disableAutomaticPackageResolution` | `xcode-27` | Fresh runner, built project | Yes | Same as #9 | ~1–3 min | Files missing from ZIP, remote dependency, broken relative package path | `logs/offline-rebuild.log`, `offline-rebuild.err` |
| 11 | Release simulator build (Release configuration) | `xcode-27` | Xcode 27, XcodeGen | Yes | Same as #9 | ~1–2 min | Release-only compile error, signing flag issue | `logs/release-build.log`, `built-app/FocusGarden.app` |
| 12 | Human VoiceOver + real-device feel | Physical iPhone/iPad + person (borrowed or none) | Apple hardware, not in CI | **No** | Before submission if possible | 30–60 min | Labels confusing, rotor/order issues, gesture conflicts, haptics/motion discomfort | Notes / manual findings; optional recording |
| 13 | Real-hardware checks (camera, LiDAR, Pencil, cellular, BLE, battery/thermal, 120 Hz) | Physical device | Apple hardware | **No** | N/A for this app (none used) | — | Device-only behaviours | — |

## 3. Test data and determinism

- **Deterministic completion:** `-uiTesting` launch argument makes the session
  2 seconds, resets the test `UserDefaults` suite and avoids waiting 25 minutes.
  `FocusCore` still has fixed-duration unit tests for real `durationMinutes`.
- **Identifiers:** `startFocusButton`, `openGardenButton`, `sessionStateLabel`,
  `bloomNoticeLabel`, `gardenCountLabel`, `timerLabel`. UI tests query
  identifiers, not visible copy, where possible.
- **Persistence isolation:** app-host tests use a random `UserDefaults` suite
  per test and remove it in `defer`; UI tests use a dedicated suite cleared on
  launch.
- **No network anywhere:** no remote packages, no URLSession, no analytics; the
  validator enforces the static part of this.

## 4. What "done" means per layer

| Layer | Definition of done |
| --- | --- |
| Core tests | Linux and Windows jobs green; local Windows optional |
| Xcode build | `inspect-xcode.sh` prints Xcode ≥ 27; build green with logs uploaded |
| Simulator unit tests | `Executed 2 tests, with 0 failures` in `unit-tests.log` |
| UI flow | `testFocusFlowNavigationAndScreenshots` passed; 3 named screenshots + recording exported |
| Accessibility audit | `testAccessibilityAudit` passed on Home and Garden; failure diagnostics uploaded if not |
| Release gate | `validate-submission.sh` prints `Verdict: PASS`; offline-clean rebuild succeeds; SHA-256 recorded |
| Human layer | Manual checklist in `research/submission-requirements.md` §5 completed; limitations stated honestly |

## 5. Known gaps in automated coverage

- Dynamic Type large-size and dark-mode matrix jobs are documented patterns, not
  yet wired as separate workflow jobs.
- Screenshot baseline diffing is intentionally not enforced; screenshots are
  evidence for review. See `research/simulator-testing.md` §3 for how to add
  tolerance-based baselines if needed.
- The accessibility audit is heuristic; VoiceOver ergonomics, cognitive load
  and real-device feel remain human checks.
- The offline scan is static; it cannot prove the absence of every dynamic
  network path. The app uses no networking APIs at all.
