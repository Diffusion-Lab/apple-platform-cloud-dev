# Verification log

**Date:** 2026-12-17 · **Repo:** <https://github.com/spaxe-dev/apple-platform-cloud-dev> (public) ·
**Billing:** no card, no paid services; standard GitHub-hosted runners only.

This log records what was actually executed, what failed, what was changed,
and what remains unverified. Run logs are on GitHub at
`https://github.com/spaxe-dev/apple-platform-cloud-dev/actions/runs/<id>`.

## Final verification summary

| Check | Run | Runner | Result |
| --- | --- | --- | --- |
| Xcode 27 image probe | [50156651125](https://github.com/spaxe-dev/apple-platform-cloud-dev/actions/runs/50156651125) | `xcode-27` | **Success**, 29 s. macOS 27.0.1 (26A434), Xcode 27.1 (27A9275), Swift 6.4 (swiftlang-6.4.0.34.1), iPhone Simulator SDK 27.1, iOS 27.0/27.1/27.2 + tvOS/watchOS/visionOS 27.x runtimes, 3 cores, 7.5 GB RAM, iPhone 17 selected on iOS 27.2 |
| CI — Linux core, Windows core, Xcode 27 build + simulator unit tests | [50160306411](https://github.com/spaxe-dev/apple-platform-cloud-dev/actions/runs/50160306411) | `ubuntu-latest`, `windows-latest`, `xcode-27` | **See "Final runs" below** (status recorded after completion) |
| Simulator UI tests + accessibility audit + screenshots + gallery | [50160328265](https://github.com/spaxe-dev/apple-platform-cloud-dev/actions/runs/50160328265) | `xcode-27` | **See "Final runs" below** |
| Release validation + offline-clean rebuild | [50160343166](https://github.com/spaxe-dev/apple-platform-cloud-dev/actions/runs/50160343166) | `xcode-27` | **Success** (~2.5 min). `Verdict: PASS`, 18 passed checks, 0 warnings, 0 failures, 35 entries, 20,982 bytes, SHA-256 `8791330a8c1116f0478a0b2f7210d73a8161c3cc7272409a64fb5ce6201653f6`; offline-clean rebuild succeeded; includes `Brand.swift` |
| Blacksmith live job | — | — | **Not executed** (no account/app). Configuration and billing verified from docs only |

### Final CI run 50160306411

*(Filled in after completion — see section below.)*

### Final simulator run 50160328265

*(Filled in after completion — see section below.)*

## Timeline of executed work

### A. Xcode 26.6 development runs on `macos-latest` (temporary, before switching to Xcode 27)

These runs were used to debug project configuration, Swift code and the
simulator pipeline. `macos-latest` resolved to macOS 26.7.3 arm64 with **Xcode
26.6** default and **no Xcode 27 installed** — it is therefore **not** valid
for the Xcode 27 submission requirement, which is why final workflows use
literal `xcode-27`. Setting `REQUIRE_XCODE_MAJOR=26` was a temporary dev-only
override.

1. **First macOS job ever started on the org repo — 50123864394** (failure at
   `xcodegen generate`): XcodeGen error `Unable to find target named
   "FocusCore" in "FocusGarden.xcodeproj"`. Cause: `coverageTargets` listed
   the package target `FocusCore`, which is not an Xcode project target. Fix:
   removed `coverageTargets`. macOS job had waited ~5.5 min to start.
2. **50128911904 — success** (5m11s total after job start; 18:40:51–18:46:02):
   - Linux core job: passed.
   - macOS: selected Xcode 26.6, generated project, resolved local package
     `FocusCore`, built for testing, ran **2 `GardenStoreTests` — passed**
     (1.437 s and 2.352 s; XCTest total 3.789 s).
   - Build step first failed *after* `** TEST BUILD SUCCEEDED **` because
     `grep -c 'error:'` with no matches returned exit 1 under `pipefail`.
     Fixed by piping through `cat` and `|| true`.
   - Compiler warnings from Swift 6 actor isolation in UI tests were fixed by
     marking `FocusGardenUITests` `@MainActor`; remaining warnings were 3
     benign `appintentsmetadataprocessor` "No AppIntents.framework" messages.
3. **50137160904 — success** (3m19s): first run including the **Windows** job.
   - Linux: 9 FocusCore tests passed.
   - **Windows**: `tryswift/setup-swift@v1.3.0` installed Swift **6.4.1**
     (`x86_64-unknown-windows-msvc`); build 35.79 s; all **9 tests passed**
     (`[1/9]…[9/9]`), job took 2m16s.
   - macOS: Xcode 26.6 build + 2 simulator unit tests passed.

### B. Simulator phase probes on `macos-latest` (Xcode 26.6)

4. **50135121160 — success** (8m15s total): probe with separate
   timeout-guarded steps to measure simulator operations:
   - simulator boot (`simctl boot` + `bootstatus -b`): ≈2–3 min cold
   - `simctl install`: **48.5 s**
   - `simctl launch`: **47.8 s**
   - `simctl io screenshot`: **15.8 s** (PNG 172 KB, "Wrote screenshot…")
   - `simctl spawn log show` (filtered, 2 min): **33.7 s**
   - `simctl shutdown`: **17.2 s**
   - Lesson: cold CoreSimulator is slow on 3-core runners; total job minutes,
     not seconds, are the realistic unit.
5. **50136975813 — failure (useful)** (14m46s): full probe including UI tests,
   attachment export and gallery:
   - `testFocusFlowNavigationAndScreenshots` **passed in 30.859 s**, produced
     `01-home-idle`, `02-home-bloom-earned`, `03-garden-one-bloom` and an
     automatic `Screen Recording …mp4`.
   - `testAccessibilityAudit` **failed in 94.164 s** at line 51 (Home):
     `Text clipped` — "Text of this SwiftUI.AccessibilityNode may be clipped at
     larger Dynamic Type sizes." Element screenshot showed the timer `00:02`
     inside a fixed 250-pt `ZStack` frame.
   - `xcrun xcresulttool export attachments` worked and produced the manifest,
     failure App/Element screenshots, issue description text and screen
     recording. First gallery build included 5 PNGs (duplicated automatic
     failure screenshots).
   - Fixes: (a) removed the fixed `ZStack` frame around the text; ring uses
     `@ScaledMetric(relativeTo: .largeTitle)`; timer/status text use flexible
     sizing; (b) gallery builder filters failure/automatic `App Screenshot` /
     `Element Screenshot` / `Complete Issue Description` attachments, keeps the
     host screenshot and videos; (c) UI test runtime capped with
     `-test-timeouts-enabled YES -default-test-execution-time-allowance 120
     -maximum-test-execution-time-allowance 180`; (d) `open -a Simulator`
     before UI tests; (e) full `simctl log collect` disabled by default because
     it is slow (`COLLECT_LOGARCHIVE=1` to opt in).

### C. Runner-scheduling findings (important for reproduction)

- Org repo `Diffusion-Lab/apple-platform-cloud-dev` (free org, public repo):
  macOS jobs repeatedly stayed **queued for 10–13 minutes** while Linux jobs
  ran and while identical literal-label jobs on the personal public repo
  started in seconds. A literal `runs-on: macos-latest` probe job on the org
  repo ran, but jobs using `runs-on: ${{ vars.MACOS_RUNNER || 'xcode-27' }}`
  stayed queued even though the evaluated labels were `["macos-latest"]`
  (run 50127589399: `literal` succeeded, `expression` and
  `expression-no-var` queued).
- Resolution: canonical repo moved to public personal repo
  `spaxe-dev/apple-platform-cloud-dev`; workflows use **literal**
  `runs-on: xcode-27`; Blacksmith switching uses `scripts/use-blacksmith.sh`
  (literal rewrite) instead of `vars` expressions. Org repo remains a mirror.
- We cannot fully explain GitHub's scheduler behaviour; both the org queue and
  the expression behaviour are recorded here as observed facts, not as general
  GitHub claims.

### D. Xcode 27 probe (personal public repo)

6. **50156651125 — success (29 s)** on literal `xcode-27`:
   - macOS 27.0.1 (26A434), arm64, 3 cores, 7,516,192,768 bytes RAM (~7 GiB)
   - `/Applications/Xcode_27.1.app` active; Xcode **27.1** build **27A9275**
   - Swift 6.4, iPhone Simulator SDK **27.1**
   - Runtimes: iOS 27.0 (24A434), 27.1 (24A94425), 27.2 (24B8117) plus an
     `iOS-27-2-iPhone19-4` variant; tvOS 27.0/27.2; watchOS 27.0/27.2;
     visionOS 27.0/27.2
   - `list-simulators.sh --pick 'iPhone 17'` selected iPhone 17 on **iOS 27.2**
   - `inspect-xcode.sh` with `REQUIRE_XCODE_MAJOR=27` passed.

### E. Release-validation iterations (Xcode 27)

7. **50157099887 — failure** (32 s): `Build Release` ran from repo root:
   `xcodebuild: error: 'FocusGarden.xcodeproj' does not exist.` Fix: use
   `-project "$APP_DIR/FocusGarden.xcodeproj"`.
8. **50157590911 — failure** (55 s): same error because the fix was not yet
   pushed: `scripts/sync-workflows.sh` ended with `[[ "$CHECK" == "1" ]] &&
   echo`, which returns 1 when `CHECK=0` under `set -e`, aborting the
   sync→commit→push chain. Fixed with an `if` block.
9. **50157928042 — failure** (1m50s): build, staging, ZIP and validator all
   passed (18 checks, 0 warnings), but the offline-clean rebuild path was wrong:
   the ZIP structure is `FocusGarden/FocusGarden/FocusGarden.xcodeproj` (root
   folder / project folder / project). Also the validator warned about a
   transient `.swiftpm` directory copied into the ZIP. Fixes: correct path;
   `rsync --exclude '.swiftpm'`.
10. **50158437359 — success** (2m37s) on `xcode-27`:
    - Release simulator build succeeded; ZIP staged and validated:
      `Verdict: PASS`, 18 passed checks, 0 warnings, 0 failures, 34 entries,
      20,320 bytes, SHA-256 `9d9a21e5ad88cb7cdfde975dbf40946e035afd3ded606823541fa2d69fcfa3a7`;
      app bundle `com.spaxedev.FocusGarden`, executable `FocusGarden`,
      minimumOS 18.0, Mach-O confirmed; offline-clean rebuild succeeded.
11. **50160343166 — success** (~2.5 min) after contrast/brand-colour fix:
    - `Verdict: PASS`, 18 checks, 0 warnings, 0 failures, **35 entries**,
      20,982 bytes, SHA-256 `8791330a8c1116f0478a0b2f7210d73a8161c3cc7272409a64fb5ce6201653f6`;
      ZIP includes `Brand.swift`, generated `.xcodeproj` and shared scheme;
      offline-clean rebuild from unzipped archive succeeded. The generated
      `FocusGarden.xcodeproj` from this artifact was copied into the repo and
      committed so judges and the repo have the project without running
      XcodeGen.

### F. Final simulator UI run on Xcode 27

12. **50157087771 — failure** (~14 min) on `xcode-27`, source commit with timer
    layout fix:
    - Functional UI test **passed (19.682 s)**: start button → 2-second session
      → bloom notice → Garden "1 bloom"; 3 named screenshots attached.
    - Accessibility audit **failed**: line 51 (Home), `Contrast nearly passed`.
      "Complete Issue Description": `Contrast is not high enough for
      SwiftUI.AccessibilityNode unless font size is larger.` Element screenshot
      was the **"Start focus"** button: white text on bright system blue
      `#007AFF` (≈4.0:1). The earlier "Text clipped" finding was gone — the
      layout fix worked.
    - Fix: added `Brand.swift` with adaptive `brandButtonFill` (light
      `#00458F`-equivalent, white text ≈9:1) and `brandTint`; primary button
      now uses a plain button with that fill; secondary button uses dark
      blue tint. Gallery builder produced 4 images + 1 video correctly
      (`00-simctl-home.png`, `01`–`03` named attachments, recording MP4).
13. **50160328265 — final run** (Xcode 27, with contrast fix): see "Final runs"
    top section.

## Cost verification

- GitHub Actions: public repo, standard runners only. No payment method was
  added; no larger runners, no paid actions, no secrets. **₹0 spent.**
- Blacksmith, Xcode Cloud, Codemagic, Bitrise, MacStadium, MacinCloud,
  Scaleway, AWS, BrowserStack: **not used**.
- Artifacts produced: `ci-macos-logs`, `simulator-artifacts-0` (and probe
  artifacts), `ssc2027-submission`; retention 14–30 days.

## Unverified / open items

- **Blacksmith live execution** and free-tier eligibility for
  `Diffusion-Lab` / `mit-tech-club`: no account or GitHub App installed.
- **Local Windows Swift on this laptop**: toolchain not installed (multi-GB
  VS C++ workload); Windows compatibility verified on `windows-latest` instead.
- **iPad matrix job**, large Dynamic Type / dark-mode jobs, and screenshot
  baselines: configured/documented as optional or manual, not executed on
  `xcode-27`.
- **Physical-device behaviour** (performance, haptics, camera/ARKit, Pencil feel,
  VoiceOver ergonomics, watch/vision/tv sensors): cannot be verified in CI.
- **Apple judging environment** is not reproduced; submission rules were taken
  from Apple's official pages on 2026-12-17 and may change before the window.
