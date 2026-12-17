# Simulator testing without an iPhone

**Research date:** 2026-12-17
**Scope:** how this repository builds, boots, installs, launches, tests,
screenshots and records a SwiftUI iOS app on ephemeral GitHub-hosted macOS
runners, and where simulator testing stops being equivalent to a real device.

## 1. XCTest layers

| Layer | What it proves | In this repo | Runs on |
| --- | --- | --- | --- |
| **Unit tests (pure Swift)** | State machine, calculation, formatting, Codable models | `FocusCore/Tests/FocusCoreTests/FocusSessionTests.swift` — 9 tests | Windows locally (`swift test`), Linux CI job `core-tests`, macOS automatically as part of the app build |
| **Unit tests (app host)** | Store behaviour, timer task, UserDefaults persistence | `FocusGarden/Tests/GardenStoreTests.swift` — `testCompletingSessionAddsAndPersistsBloom`, `testPauseStopsTheClock` | iOS Simulator via `xcodebuild test-without-building -only-testing:FocusGardenTests` in `ci.yml` |
| **Integration tests** | Several real objects working together through public APIs | Not a separate target here; add to `FocusGardenTests` and exercise `GardenStore` + real `UserDefaults` suite + timer task | iOS Simulator |
| **UI tests (XCUITest)** | A user can launch the app, tap, navigate, see expected text/elements | `FocusGardenUITests.testFocusFlowNavigationAndScreenshots` | iOS Simulator, `simulator-tests.yml` |
| **Launch tests** | Cold launch reaches the first screen | `waitForExistence(timeout: 15)` on `startFocusButton` after `app.launch()`; add `XCTMeasureOptions` / repeated launches if measuring startup | iOS Simulator |
| **Navigation tests** | Tapping "Open garden" pushes the garden screen and shows state carried from home | `openGardenButton.tap()` → asserts `gardenCountLabel == "1 bloom"` | iOS Simulator |
| **State management tests** | Fast session completes; state moves idle → running → completed; pause freezes remaining time | `GardenStoreTests` and the UI test's wait for `bloomNoticeLabel` | Simulator |
| **Data persistence tests** | Blooms survive a new store instance via UserDefaults | `GardenStoreTests.testCompletingSessionAddsAndPersistsBloom` creates a second `GardenStore(defaults: defaults)` | Simulator |
| **Accessibility audit** | Automated accessibility heuristics | `testAccessibilityAudit` calls `try app.performAccessibilityAudit()` on Home and Garden | iOS Simulator |
| **Screenshot capture** | Visual evidence and baseline candidates | `attachScreenshot(named:app:)` uses `XCTAttachment(screenshot:)` with `.keepAlways`; host-side `xcrun simctl io … screenshot` | iOS Simulator |

### Test modes used by the example

- Normal launch: 25-minute focus duration.
- `-uiTesting` launch argument: uses a separate `UserDefaults` suite
  (`focusgarden.uitests`), clears stored blooms, and starts a deterministic
  **2-second** session so a UI test can observe completion without waiting 25
  minutes. This is test-only configuration in `GardenStore.init`; it does not
  require network access or test-only code paths in `FocusCore`.
- `-fastSession` can be passed on its own for manual simulator demos.

## 2. Running simulators headlessly in CI

GitHub-hosted macOS runners have no interactive desktop session; the
`simulator-tests.yml` job boots a CoreSimulator device without opening
Simulator.app and drives it with `xcrun simctl` and `xcodebuild`. That works:
the run's real output is recorded in `reports/verification-log.md`.

The pipeline in `scripts/run-simulator-tests.sh` is:

1. **Discover** — `scripts/list-simulators.sh` reads
   `xcrun simctl list devices available --json`, parses the iOS runtime
   version and picks an exact device name on the newest installed iOS runtime
   (default `iPhone 17`; override with `DEVICE_NAME` or `SIM_UDID_OVERRIDE`).
2. **Boot** — `xcrun simctl boot "$UDID"` then
   `xcrun simctl bootstatus "$UDID" -b` waits until SpringBoard is ready.
   `trap cleanup EXIT` always shuts the device down.
3. **Build once** — `xcodebuild build-for-testing -project FocusGarden.xcodeproj
   -scheme FocusGarden -destination "platform=iOS Simulator,id=$UDID"
   -derivedDataPath "$DERIVED_DATA" -resultBundlePath build.xcresult
   CODE_SIGNING_ALLOWED=NO`. Simulator builds need no code-signing identity,
   Apple Developer team or provisioning profile.
4. **Install** — `xcrun simctl install "$UDID" "$APP_PATH"` with the `.app`
   from `$DERIVED_DATA/Build/Products/Debug-iphonesimulator/FocusGarden.app`.
5. **Launch** — `xcrun simctl launch "$UDID" com.spaxedev.FocusGarden`.
6. **Screenshot** — after a short settle delay,
   `xcrun simctl io "$UDID" screenshot screenshots/simctl-home.png`.
7. **Terminate** — `xcrun simctl terminate "$UDID" com.spaxedev.FocusGarden`.
8. **UI tests** — `xcodebuild test-without-building -xctestrun <file>
   -destination "platform=iOS Simulator,id=$UDID"
   -only-testing:FocusGardenUITests -resultBundlePath ui-tests.xcresult`.
9. **Logs** — `xcrun simctl spawn "$UDID" log show --last 8m --style compact
   --predicate 'process == "FocusGarden" OR process == "FocusGardenUITests-Runner"'`
   plus `log collect --last 8m --output simulator.logarchive`.
10. **Attachments** — `xcrun xcresulttool export attachments --path
    ui-tests.xcresult --output-path screenshots/xcattachments`; the manifest is
    converted into a static `gallery.html` by `scripts/build-gallery.py`.
11. **Shutdown** — the exit trap runs `xcrun simctl shutdown "$UDID"`, and the
    workflow also runs `xcrun simctl shutdown all` with `if: always()`.

### Simulator inventory on the `xcode-27` image

From the `xcode-27-arm64` runner image README (image version
20261123.0387.2; verify live with `scripts/list-simulators.sh`):

| Runtime | Devices |
| --- | --- |
| iOS 27.0 | iPhone 17, iPhone 17e, iPhone 18 Pro, iPhone 18 Pro Max, iPhone Air, iPad (A16), iPad Air 11-inch (M4), iPad Air 13-inch (M4), iPad mini (A17 Pro), iPad Pro 11-inch (M5), iPad Pro 13-inch (M5) |
| iOS 27.1 | iPhone Duo |
| iOS 27.2 | iPhone 17, iPhone 17e, iPhone 18 Pro, iPhone 18 Pro Max, iPhone Air, iPad (A16), iPad Air 11-inch (M4), iPad Air 13-inch (M4), iPad mini (A20 Pro), iPad Pro 11-inch (M5), iPad Pro 13-inch (M5) |
| tvOS 27.0 / 27.2 | Apple TV 4K (3rd/4th generation), 1080p variants |
| watchOS 27.0 / 27.2 | Apple Watch SE 3, Series 12, Ultra 4 (two sizes each) |
| visionOS 27.0 / 27.2 | Apple Vision Pro |

`simulator-tests.yml` runs an optional second macOS job on
`iPad Pro 11-inch (M5)` when dispatched with `run_ipad_matrix=true`, covering a
second form factor without adding the cost to every PR.

### Simulator interactions and system conditions

These `simctl` facilities exist for deeper tests; add them as the app grows:

| Need | Command (documented `simctl` interface — run `xcrun simctl help <cmd>` on the runner to confirm syntax for your Xcode) |
| --- | --- |
| Grant/revoke a permission (camera, photos, location, contacts, notifications) | `xcrun simctl privacy <udid> grant <service> <bundle-id>` / `revoke` / `reset` |
| Push a local test notification payload | `xcrun simctl push <udid> <bundle-id> payload.apns` |
| Deterministic status bar for screenshots | `xcrun simctl status_bar <udid> override --time "9:41" --batteryState charged --batteryLevel 100 --wifiBars 3` |
| Deep link / URL handling | `xcrun simctl openurl <udid> <url>` |
| Add media to the photo library | `xcrun simctl addmedia <udid> <file>` |
| Light/dark appearance | `xcrun simctl ui <udid> appearance light|dark` |
| Set locale, language and accessibility preferences | Pass launch arguments such as `-AppleLanguages (hi)` / `-AppleLocale hi_IN`; accessibility settings are best toggled by launch arguments or with `simctl ui` where supported (check `xcrun simctl ui --help` on the runner) |

**Network restrictions:** an iOS Simulator shares the Mac host's network stack.
There is no built-in "airplane mode" toggle for the simulator, and CI runners
cannot easily cut the network only for the simulator process. For an offline
submission, test offline behaviour by (a) designing the app to use only bundled
resources and local persistence, (b) statically scanning Swift sources for
networking APIs (the submission validator does this), and (c) optionally
blocking the app's endpoints at the URL loading layer during a dedicated test.
Do not depend on a simulator network toggle for compliance.

## 3. Screenshot and visual-regression testing

### Capture

- **XCUITest attachments** (implemented): `XCTAttachment(screenshot: app.screenshot())`
  with `lifetime = .keepAlways`, named `01-home-idle`, `02-home-bloom-earned`,
  `03-garden-one-bloom`. After `xcodebuild`, export them with
  `xcrun xcresulttool export attachments`. `scripts/build-gallery.py` turns the
  manifest into `gallery.html` + `screenshots/gallery/` for local browser
  review.
- **Host-side `simctl` screenshot** (implemented): captures the real app after
  `simctl launch`, before UI tests run, at full simulator resolution
  (`simctl-home.png`).
- **Screen recording** (implemented in `run-simulator-tests.sh`):
  `xcrun simctl io <udid> recordVideo --codec h264 --force screenshots/simctl-home.mp4 &`,
  then `simctl launch`, screenshot, `simctl terminate`, and stop the recorder
  with `kill -INT <pid>` (with TERM fallback). The clip is included as
  `videos/00-simctl-home.mp4` in `gallery.html`. XCUITest additionally attaches
  a screen recording automatically when a UI test **fails** (successful runs do
  not include one; the explicit `simctl` recording covers the demo).
- **Xcode result bundle**: upload the `.xcresult` for richer test logs and
  attachments; downloadable from the run artifact.

### Compare against baselines

The repository captures screenshots; it intentionally does **not** fail PRs on
pixel differences out of the box, because exact pixel equality is brittle
across Xcode point releases, macOS versions and GPU rendering. When you want
automated visual regression:

1. Pin the runner (`xcode-27`), device (`iPhone 17`), runtime (the traffic
   simulator runtime in the image) and appearance (light, `status_bar` override).
2. Commit baseline PNGs under `tests/baselines/` generated by the same runner
   and Xcode version; regenerate intentionally with a `workflow_dispatch`
   "update baselines" artifact workflow.
3. Compare with a tolerance-based tool (for example a small Pillow/NumPy
   script in CI, or the open-source `pointfreeco/swift-snapshot-testing`
   package if you accept a remote Swift package during development). Fail when
   the percentage of changed pixels exceeds a threshold and upload a diff image
   plus both screenshots as artifacts.
4. Treat screenshot diffs as **signals for human review**, not as a correctness
   oracle: fonts, anti-aliasing and Dynamic Type rendering can change between
   OS betas.

### Multiple screen sizes

- Run the same UI test bundle on more than one destination. In Actions, a
  `strategy.matrix.device: [iPhone 17, iPad Pro 11-inch (M5)]` with one job
  per device gives parallel screenshots; remember the Free plan allows at most
  **5 concurrent macOS jobs** and public-repo jobs are free but not instant.
- `simulator-tests.yml` already exposes a manual `run_ipad_matrix` switch that
  adds one iPad job, keeping the everyday PR run to one iPhone.
- To test Dynamic Type, launch the same UI test with
  `app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]`
  and capture screenshots; compare layout visually and with the audit's text
  clipping check.

## 4. Accessibility testing

See `research/accessibility-testing.md` for the full guide. Summary:

- **Automate:** `performAccessibilityAudit()` on key screens (implemented as
  `testAccessibilityAudit`), element existence and labels via
  `accessibilityIdentifier`/label assertions, Dynamic Type launch variants,
  Reduce Motion code paths (the app reads
  `@Environment(\.accessibilityReduceMotion)` and disables the ring animation),
  contrast and hit-region heuristics, and screenshot inspection at large text
  sizes.
- **Human review remains required for:** whether labels make sense in context,
  VoiceOver reading order and phrasing, whether custom gestures have accessible
  alternatives, motion comfort, audio/haptic feedback, and real assistive-device
  use.

## 5. What a simulator still cannot validate

| Area | Limitation |
| --- | --- |
| Performance and resources | Simulator runs on an M1 Mac with host CPU/RAM; no honest battery, thermal or low-memory signal |
| Haptics and 120 Hz | No Taptic Engine; ProMotion smoothness is not reproduced |
| Camera, LiDAR, ARKit, Face ID | No physical sensors; camera/ARKit unavailable or non-representative |
| Real network conditions | Shares the macOS host network; no cellular radio or real Wi-Fi variability |
| Bluetooth and accessories | No real BLE/MFi accessory pairing; external keyboards can be represented but not all accessory behaviour |
| Apple Pencil | Pencil interactions can be coded and exercised with a pointer, but pressure, tilt and hover feel are not testable |
| VoiceOver runtime experience | Accessibility metadata/audits can be automated; actual speech + rotor/gesture ergonomics need a device and a person |
| Device-specific UI | Dynamic Island, always-on display, ProMotion, external displays and Stage Manager nuances vary by hardware |
| Distribution | Simulator builds are unsigned; installing on a real device or TestFlight requires signing, a paid developer program for distribution, and a Mac/device flow |

**Temporary real-device access:** commercial device clouds (BrowserStack App
Live from $39/month, LambdaTest, Sauce Labs) and Xcode Cloud/TestFlight require
paid plans or an Apple Developer Program membership. None fits ₹200/month.
For the Swift Student Challenge, judges run the submitted project themselves;
you are not required to own an iPhone. Simulator testing is the intended
zero-cost primary loop, with the limitations above acknowledged explicitly.

### Practical device-testing options ranked

1. **Do nothing extra:** rely on simulator + accessibility audit + offline
   validation, and state the physical-device gaps honestly in your project
   notes. Free, sufficient for most SSC entries.
2. **Borrow a capable friend/classmate's Mac + iPhone for 30 minutes** (with
   permission) to run the project in Xcode and test VoiceOver/haptics: free,
   but requires access and is not reproducible in CI.
3. **One-time paid device-cloud trial:** BrowserStack gives 30 minutes of App
   Live and 100 minutes of App Automate on trial; check current terms and do
   not enable a subscription. Outside the approved workflow.
4. **Paid subscription:** not approved; exceeds ₹200/month.

## 6. Commands cheat-sheet (macOS with Xcode 27)

```bash
# What is installed?
bash scripts/inspect-macos-runner.sh
bash scripts/inspect-xcode.sh
bash scripts/list-simulators.sh

# Full pipeline (boot → build → install → launch → screenshot → UI tests → logs → shutdown)
bash scripts/run-simulator-tests.sh

# Manual subset
UDID="$(bash scripts/list-simulators.sh --pick 'iPhone 17')"
xcrun simctl boot "$UDID" && xcrun simctl bootstatus "$UDID" -b
xcodebuild build-for-testing -project FocusGarden.xcodeproj -scheme FocusGarden \
  -destination "platform=iOS Simulator,id=$UDID" -derivedDataPath /tmp/dd \
  -resultBundlePath /tmp/build.xcresult CODE_SIGNING_ALLOWED=NO
xcrun simctl install "$UDID" /tmp/dd/Build/Products/Debug-iphonesimulator/FocusGarden.app
xcrun simctl launch "$UDID" com.spaxedev.FocusGarden
sleep 3
xcrun simctl io "$UDID" screenshot /tmp/home.png
xcrun simctl terminate "$UDID" com.spaxedev.FocusGarden
xcrun simctl shutdown "$UDID"
```

The workflow files are the source of truth for paths and environment variables.
