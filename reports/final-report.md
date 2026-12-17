# Apple-platform cloud development on Windows — final report

**Date:** 2026-12-17
**Canonical repository:** <https://github.com/spaxe-dev/apple-platform-cloud-dev>
(public) · **Mirror:** <https://github.com/Diffusion-Lab/apple-platform-cloud-dev>
**Budget:** ₹0/month preferred, ₹200/month hard ceiling
**Rates used:** ₹92.2136/USD, ₹98.60/EUR (open.er-api.com, 2026-12-17)

---

## 1. The answer

**Yes — you can realistically build, test, inspect and submit a high-quality
Swift Student Challenge 2027 application without owning an iPhone, Mac or
Xcode, for ₹0/month.** The working recipe is:

1. **Write and unit-test the brain locally on Windows.** Put models, timers,
   algorithms, parsing and persistence logic in a Foundation-only Swift package
   (`FocusCore`) and run `swift test` with the official Swift for Windows
   toolchain (or the same tests on free Linux/Windows CI runners).
2. **Keep the SwiftUI app thin.** Edit SwiftUI views as text in VS Code. Commit
   an XcodeGen `project.yml` and the generated, ordinary
   `FocusGarden.xcodeproj` (an Xcode **app** project, not a bare package).
3. **Build with real Xcode 27 on a public GitHub repo's free macOS runner.**
   `ci.yml` uses the standard `xcode-27` GitHub-hosted runner (macOS 27, Xcode
   27.1, iOS 27.x simulators). Standard runners are free and unlimited on
   public repositories; no card, no Blacksmith, no subscription.
4. **Run simulator UI tests, accessibility audits, screenshots and recordings
   in CI.** `simulator-tests.yml` boots an iPhone/iPad simulator headlessly,
   installs and launches the app, captures screenshots, runs XCUITests and
   `performAccessibilityAudit()`, collects logs and exports a gallery + video.
5. **Inspect by artifact, not remote desktop.** Download
   `simulator-artifacts-0`, open `gallery.html` in a browser on Windows.
6. **Package and validate the submission in CI.** `release-validation.yml`
   produces `FocusGarden-SSC2027.zip` (Xcode app project + local Swift package),
   runs 18 mechanical checks against the published 2027 rules, and rebuilds the
   project from the unzipped archive with a clean DerivedData and
   `-disableAutomaticPackageResolution`.

**Platform recommendation:** a universal **iPhone/iPad (iOS/iPadOS)** app. It
has the most mature headless simulator/test/screenshot path, the same target
covers iPad, and Apple's 2027 rules allow any Apple platform. macOS is feasible
but harder to test and screenshot headlessly; visionOS, tvOS and watchOS have
larger hardware-validation gaps; details in §6.

**Submission format recommendation:** a full **Xcode app** (`.xcodeproj` with an
app target). Swift Playgrounds 4.7 app playgrounds are eligible but Swift
Playgrounds does not run on Windows, so authoring/validating one without Apple
hardware is impractical. A plain Swift Package is explicitly **not** eligible;
`FocusCore` is only a dependency inside the eligible app project.

---

## 2. What was actually executed

Every run below is on the public `spaxe-dev` repo using free standard runners.
The complete log with timings and failures fixed is in
`reports/verification-log.md`.

| Verification | Run | Runner | Result |
| --- | --- | --- | --- |
| Xcode 27 image probe | [50156651125](https://github.com/spaxe-dev/apple-platform-cloud-dev/actions/runs/50156651125) | `xcode-27` | Passed. macOS 27.0.1, **Xcode 27.1 (27A9275)**, Swift 6.4, iPhone Simulator SDK 27.1, iOS 27.0/27.1/27.2 runtimes, iPhone 17 selected; 3 cores, 7.5 GB RAM |
| CI: Linux + Windows core tests, Xcode 27 build, simulator unit tests | [50162608831](https://github.com/spaxe-dev/apple-platform-cloud-dev/actions/runs/50162608831) | `ubuntu-latest`, `windows-latest`, `xcode-27` | **Passed in 6m21s.** Linux 9/9 tests; Windows 9/9 tests (Swift 6.4.1); Xcode 27.1 build + 2/2 simulator unit tests; logs and `.xcresult` uploaded |
| Simulator UI tests + accessibility audit + screenshots + video + gallery | [50162627043](https://github.com/spaxe-dev/apple-platform-cloud-dev/actions/runs/50162627043) | `xcode-27` | **Passed in 11m22s.** 2 UI tests, 0 failures (audit 33.6 s, flow 22.9 s); 4 PNGs, 66 KB H.264 video, `gallery.html`. Earlier runs found and fixed a "Text clipped" layout issue and a button contrast issue |
| Release validation + offline-clean rebuild | [50162640827](https://github.com/spaxe-dev/apple-platform-cloud-dev/actions/runs/50162640827) | `xcode-27` | **Passed in 2m24s.** `Verdict: PASS`, 18 passed checks, 0 warnings, 0 failures, 35 entries, 20,982 bytes, SHA-256 `6298a575…991541`; offline-clean rebuild succeeded |
| Blacksmith live job | — | `blacksmith-6vcpu-macos-27` | **Not executed** (no account/app installation); labels, specs and billing verified from official docs; switch script included |

---

## 3. The Blacksmith finding (short version)

Blacksmith advertises **3,000 free minutes per month**, but those are **x64
2-vCPU minutes per organisation**, converted at each runner's rate. The
smallest macOS runner is **Apple M4 6 vCPU / 24 GB**, and Blacksmith documents:

> `1 macOS 6vCPU minute = 20 x64 2vCPU minutes`

So the free allowance is **150 macOS minutes/month** (250 if you use flex
scheduling, which may delay jobs up to 24 h; 75 on 12 vCPU). Blacksmith
accounts are **GitHub organisations only**; personal repos are not supported.
Paid macOS is $0.08/min (₹7.38/min), so the entire ₹200 ceiling buys **27 paid
minutes**.

| Job | Credit per job | Jobs inside 3,000 | Cost of the next job |
| --- | ---: | ---: | ---: |
| 10-min build | 200 | **15** | $0.80 (₹74) |
| 20-min simulator test | 400 | **7** | $1.60 (₹148) |
| 30-min full CI | 600 | **5** | $2.40 (₹221) |
| 60-min debug | 1,200 | **2** | $4.80 (₹443) |

A "moderate" month (280 macOS minutes) costs **$10.40 ≈ ₹959** on Blacksmith
after the free credit; the same work on a **public GitHub repo is ₹0**. A
60-minute debugging session uses 40% of the free month.

Other verified facts: no concurrency caps, free co-located cache (25 GB/repo/
week, 7-day eviction), artifacts live in GitHub artifact storage, no published
standard job timeout (set `timeout-minutes`; flex max 8 h), monthly reset with
no documented rollover, no general student credit, $0 blocking spend limit
available in org settings. Blacksmith is configured as an **optional org-only
overflow** via `scripts/use-blacksmith.sh`; it is not the default. Full detail:
`research/blacksmith-analysis.md` and `reports/blacksmith-feasibility-report.md`.

---

## 4. Provider comparison

| Provider | Cheapest useful option | Free allowance | Verdict |
| --- | --- | --- | --- |
| **GitHub-hosted `xcode-27`, public repo** | ₹0 | **Unlimited standard-runner minutes on public repos** (including macOS) | **Chosen.** Xcode 27.1, iOS 27 simulators, zero setup beyond a public repo; verified live |
| GitHub-hosted, private repo | Free plan: $12 included compute ≈ **193.5 macOS min**; Pro (student) $18 ≈ 290 min | Limited per month | Only if repo must be private |
| **Blacksmith** | M4 6 vCPU/24 GB; $0.08/min paid | 150 macOS min/mo (250 flex) | Optional org overflow only; not executed |
| Codemagic (free) | Mac mini M2 | 250 macOS min/mo, 1 parallel | Best fallback if GitHub capacity is unusable; separate CI YAML |
| Bitrise Hobby | M2 Pro/M4 medium | 500 shared min/mo | Fallback; card verification; PAYG off |
| Xcode Cloud | 25 compute h/mo with **$99/yr** Apple Developer Program (₹9,129/yr ≈ ₹760/mo; India listing ₹8,700/yr) | Only with membership | Not fit: recurring paid membership; configured in Xcode |
| MacStadium | M2.S 8 GB **$109/mo** (₹10,051); M4.S 16 GB $149/mo | None | 50× over budget; dedicated Mac unnecessary |
| MacinCloud | PAYG **$4/day** (₹369) or 25 h pack ≈ $25 (₹2,305); Managed from $25/mo | 24 h managed trial only | Over ₹200 for any real pack; interactive only |
| Scaleway Apple Silicon | M1 **€0.11/h with 24 h minimum** = €2.64 ≈ ₹260 ex VAT; M4 €0.22/h; monthly €75/€149 | None | Cheapest 24 h block still over ceiling |
| AWS EC2 Mac | mac2.metal **$0.65/h, 24 h min = $15.60 (₹1,439)**; mac-m4 $1.23/h = $29.52/day | None | Over budget; setup heavy |
| BrowserStack App Live | **$39/mo** (₹3,596), 30-min trial | 30 min trial | Real-device manual checks not required; over budget |
| Student Developer Pack | GitHub Pro while verified (private included compute $12 → $18) | No extra public-repo allowance; no macOS credits | Useful for Pro/Copilot, not needed here |

Full table with sources: `research/macos-providers.md`.

---

## 5. Local Windows development: what works, what does not

Swift.org treats Windows as a Tier 1 platform: official toolchain, SwiftPM,
SourceKit-LSP and the VS Code Swift extension all run natively. It never
installs Apple SDKs, SwiftUI, UIKit, Combine or a simulator.

| Category | Examples |
| --- | --- |
| **A. Fully supported locally** | Swift editing/completion/diagnostics (VS Code + SourceKit-LSP), `swift build`, `swift test` on Foundation-only packages, SwiftPM dependencies, `swift format`, compiler warnings-as-errors, Git/agents |
| **B. Workarounds** | Writing SwiftUI as text without local Apple diagnostics (compile in CI), keeping logic in `FocusCore` so it runs locally, cloud screenshot/video for visual inspection, experimental non-Apple SwiftUI reimplementations (not reliable, not used) |
| **C. Requires macOS + Apple SDKs** | `xcodebuild`, SwiftUI/UIKit/Combine compilation, asset catalogs, signing, simulator boot/install, `simctl`, XCTest/XCUITest for app targets, `xcresulttool`, Accessibility Inspector, Instruments, Swift Playgrounds |
| **D. Requires physical Apple hardware** | Real performance/battery/thermal behaviour, 120 Hz/haptics, camera/LiDAR/ARKit/Face ID, cellular/BLE, Pencil pressure/tilt, real VoiceOver ergonomics, watch sensors, Vision Pro gaze/hands, Apple TV remote feel, APNs/Wallet/HealthKit live integration |

**Verified on Windows:** the `core-tests-windows` job installed **Swift 6.4.1**
via `tryswift/setup-swift@v1.3.0` on `windows-latest`, compiled for
`x86_64-unknown-windows-msvc` and passed all **9 FocusCore tests** (job ~2m16s
including download). The same `swift test` command works on this laptop after
installing the official toolchain and Visual Studio C++ workload; that local
install was not done here. Full guide: `research/windows-swift-development.md`.

**Rejected shortcuts:** Hackintosh/macOS VMs/pirated SDKs (unreliable and
licence-violating), iOS emulators, "SwiftUI for Windows" projects, and assuming
simulator tests validate device hardware. Do not use them.

---

## 6. Platform choice

| Criterion | iOS / iPadOS | macOS | visionOS | tvOS | watchOS |
| --- | --- | --- | --- | --- | --- |
| Cloud Xcode 27 build | Yes | Yes | Yes | Yes | Yes |
| Simulator in `xcode-27` image | **iOS 27.0/27.1/27.2** | Runner is the Mac itself (no simulator abstraction) | visionOS 27.0/27.2 | tvOS 27.0/27.2 | watchOS 27.0/27.2 (paired) |
| Headless UI tests | **Best support** | Harder (host GUI, window focus) | Possible but heavier | Possible, niche | Slower, pairing flakiness |
| `performAccessibilityAudit()` | **Works on iPhone/iPad targets** | Not the same simulator-target workflow | Limited/less documented | Limited | Limited |
| `simctl` screenshots/video | **Yes** | Needs host screen capture, not `simctl` | Window in space | Yes | Yes, small canvas |
| Untestable hardware | Camera, haptics, Pencil feel, sensors | Mac keyboard/trackpad, real perf | Gaze/hand tracking, immersion comfort | Siri Remote feel | Sensors, Crown, always-on |
| Verdict | **Recommended — universal iPhone/iPad target** | Feasible, weaker inspection | High risk | Niche | High risk |

The example sets `TARGETED_DEVICE_FAMILY = "1,2"`; an optional manual-dispatch
iPad job runs the same UI suite on `iPad Pro 11-inch (M5)`.

---

## 7. Architecture and CI as implemented

```
Windows laptop: FocusCore (swift test) + SwiftUI sources + project.yml
        │ git push / PR / workflow_dispatch
        ▼
Public GitHub repo (₹0, standard runners only)
  ci.yml                core-tests (Linux) · core-tests-windows (Windows) ·
                        xcode-build (xcode-27): inspect → select/verify Xcode 27 →
                        cache → xcodegen → resolve → build-for-testing → FocusGardenTests →
                        logs/xcresult artifacts
  simulator-tests.yml   xcode-27: boot iPhone 17 → install → launch → screenshot →
                        XCUITest (flow + accessibility audit) → logs → export attachments →
                        gallery.html → shutdown · optional iPad job
  release-validation.yml xcode-27: Release build → stage ZIP → validate-submission.sh →
                        offline-clean rebuild → upload ssc2027-submission artifact
        │ artifacts download on Windows
        ▼
Open gallery.html / validation report / FocusGarden-SSC2027.zip
```

- **Runner labels are literal:** `runs-on: xcode-27`. We initially used
  `runs-on: ${{ vars.MACOS_RUNNER || 'xcode-27' }}` and found those jobs queued
  indefinitely in the org repo while identical literal-label jobs started
  immediately (documented in the verification log). Blacksmith switching is
  therefore done by `scripts/use-blacksmith.sh` / `scripts/use-github-hosted.sh`.
- **Cost guards built in:** docs-only changes skip CI (paths filter), UI tests
  only on app/script PRs or manual dispatch, iPad matrix manual, per-job
  timeouts, per-test timeouts (120 s / 180 s max), 14/30-day artifact
  retention, opt-in simulator log archive, no larger runners, no secrets, no
  paid actions.
- **Why public?** GitHub documents standard GitHub-hosted runners as free and
  unlimited on public repositories, including macOS. The repo contains no
  secrets and the submission is meant to be public anyway.
- **Org mirror note:** `Diffusion-Lab/apple-platform-cloud-dev` exists for the
  Blacksmith org-eligibility path; its GitHub-hosted macOS jobs queued while
  the personal public repo runs immediately. Use the personal repo.
- **Self-contained project:** `FocusGarden.xcodeproj` is generated from
  `project.yml` and committed; judges do not need XcodeGen. `FocusCore` is a
  local package (`path: ../FocusCore`); `-disableAutomaticPackageResolution`
  proves the submission needs no network resolution.

Detailed docs: `architecture/development-architecture.md`,
`architecture/ci-architecture.md`, `architecture/testing-matrix.md`.

---

## 8. Testing without an iPhone

- **Unit tests:** 9 pure logic tests in `FocusCore` (run on Windows/Linux/
  macOS); 2 app-host tests in `GardenStoreTests` (timer completion +
  persistence, pause holds the clock) run in the iOS simulator.
- **UI tests:** launch, tap "Start focus", 2-second deterministic session
  (`-uiTesting` launch argument with isolated UserDefaults), see bloom notice,
  navigate to Garden, assert "1 bloom", capture screenshots.
- **Headless simulator pipeline:** verified commands: `simctl boot` /
  `bootstatus -b`, `build-for-testing`, `simctl install`, `simctl launch`,
  `simctl io screenshot`, `test-without-building`, `simctl spawn log show`,
  `xcresulttool export attachments`, `simctl shutdown`.
- **Accessibility automation:** `try app.performAccessibilityAudit()` on Home
  and Garden. An early probe flagged the timer label as "Text clipped" at
  larger Dynamic Type sizes; the ring was re-laid out so text is no longer
  constrained by a fixed 250-pt frame (`@ScaledMetric` ring, flexibly sized
  text). The codes also use semantic fonts, labels, values, header traits,
  combined flower rows, hidden decorative icons and Reduce Motion handling.
- **Automated accessibility limits:** the audit is heuristic; meaningful labels,
  VoiceOver reading order/pronunciation, rotor/gesture conflicts, cognitive
  load and real assistive hardware still need a human (ideally a borrowed
  device for 30–60 minutes) — see `research/accessibility-testing.md`.
- **Screenshots/video:** named `XCTAttachment`s plus host-side `simctl`
  screenshot; the pipeline records an explicit `simctl io recordVideo` H.264
  clip of the launch (`screenshots/simctl-home.mp4`); XCTest additionally
  attaches a screen recording on failing UI tests. `build-gallery.py` curates
  the successful named attachments plus the video into `gallery.html` while
  leaving failure diagnostics in `xcattachments/`.
- **What simulators cannot prove:** real performance/thermals/battery,
  haptics/120 Hz, camera/LiDAR/ARKit/Face ID, real cellular/Wi-Fi/BLE,
  Apple Pencil pressure/tilt/hover, genuine VoiceOver ergonomics, and
  device-specific UI. Simulator testing is **not** equivalent to device testing;
  it is enough for the SSC judging workflow, where judges run your project
  themselves.

Full method: `research/simulator-testing.md`.

---

## 9. Remote visual inspection

**Recommended loop (implemented):** push → simulator run → download
`simulator-artifacts-0` → open `gallery.html` locally. Contents:
`00-simctl-home.png`, `01-home-idle.png`, `02-home-bloom-earned.png`,
`03-garden-one-bloom.png`, and `videos/00-simctl-home.mp4` (explicit
`simctl recordVideo` clip), plus logs and `.xcresult` bundles. On a failing
UI test, XCTest's automatic failure diagnostics (App/Element screenshots, issue
text, and its own screen recording) stay in `xcattachments/`.

| Method | Ephemeral GitHub-hosted | Cost | Use |
| --- | --- | --- | --- |
| `simctl` screenshot artifact | Yes | ₹0 | Primary |
| XCUITest named attachments + auto screen recording | Yes | ₹0 | Primary |
| Static `gallery.html` | Yes | ₹0 | Primary viewing on Windows |
| SSH into running job | No (GitHub-hosted has no user SSH) | — | Not available |
| Blacksmith SSH | Yes (opt-in, org) | burns 20× credit/min | Debug only, not remote desktop |
| VNC/RDP to runner | No | — | Not possible on CI runners |
| Persistent Mac desktop (MacinCloud etc.) | N/A | ₹260–₹10,051/mo | Over budget; unnecessary |

Details: `research/visual-inspection.md`.

---

## 10. Swift Student Challenge 2027 submission

Verified from Apple's eligibility, policy and Challenge pages (fetched
2026-12-17); full checklist in `research/submission-requirements.md`.

| Requirement | 2027 rule |
| --- | --- |
| Window | **Feb 8–28, 2027**, due **Feb 28, 11:59 p.m. PST** (= Mar 1, 1:29 p.m. IST — submit early) |
| Entry cost | Free; registered Apple developer account (paid membership not required) |
| Format | **Xcode app or Swift Playgrounds app playground** in a ZIP; command-line tools and packages **not eligible** |
| Platforms | **Any Apple platform**: iOS, iPadOS, macOS, visionOS, tvOS, watchOS (new for 2027) |
| Tools | **Xcode 27** or **Swift Playgrounds 4.7**, or later |
| Size | ZIP **up to 500 MB** |
| Offline | No network reliance; all resources local; judged offline; no sign-in; no analytics/tracking |
| Experience | **Within three minutes**; English; individual work |
| Disclosure | Third-party code/assets credited with reason; **all AI usage fully disclosed**; essays written by you |
| Documents | Proof of enrollment (PDF/PNG/JPEG), dean/principal contact, essay answers, AI disclosure on the form |

**What the pipeline produces:** `FocusGarden-SSC2027.zip` (35 entries, 20 KB)
containing `FocusGarden/FocusGarden.xcodeproj` (app target + shared scheme),
SwiftUI sources/tests (including `Brand.swift`), `project.yml`, `FocusCore`
local package (Package.swift, source, tests), `README.md`, `CREDITS.md`.
Validation run `50162640827`: 18 checks passed, 0 warnings, 0 failures, no
remote packages, no networking APIs, valid Info.plist, Mach-O executable
(bundle `com.spaxedev.FocusGarden`, minimumOS 18.0), SHA-256 `6298a575…991541`,
and the ZIP rebuilt cleanly offline. The built simulator app
and logs are uploaded alongside but outside the ZIP.

**Is a Mac required by the submission?** No — the submission is a source
project ZIP judged in Xcode 27. macOS is needed to **compile, simulate and
screenshot** it, which the cloud runner provides. A Mac would only add
conveniences (local Xcode Previews, interactive Simulator, Accessibility
Inspector, Instruments, device deployment), not change the submission format.

---

## 11. Cost

**Recommended configuration: ₹0/month.** Everything above runs on standard
GitHub-hosted runners in a public repo. See `architecture/cost-model.md` for
full tables; key facts:

| Service | Monthly cost | Free allowance | Conditions |
| --- | ---: | ---: | --- |
| GitHub-hosted standard runners (public repo) | **₹0** | Unlimited minutes | Public repo; standard labels only; 5 concurrent macOS jobs; 6 h max |
| GitHub Actions artifacts/cache | **₹0** incremental | Not metered on public standard usage | Retention 14–30 days; keep artifacts modest |
| XcodeGen / Swift toolchain | **₹0** | Open source / official free | Installed on runner / optional local install |
| Blacksmith (optional, org) | ₹0 within 150 macOS min | 3,000 x64 2-vCPU min = **150 macOS min** | Org-only; $0 blocking spend limit; paid = ₹7.38/min |
| Codemagic free (fallback) | ₹0 | 250 macOS M2 min | Personal; paid overage off |
| Bitrise Hobby (fallback) | ₹0 | 500 shared min | Card verification; PAYG off |

- **Light month** (110 macOS min): ₹0 on GitHub public; ₹0 on Blacksmith;
  ₹0 on GitHub private Free; ₹0 Codemagic.
- **Moderate month** (280 macOS min): ₹0 on GitHub public; **₹959** Blacksmith;
  **₹494** over included on GitHub private; ₹0 Codemagic.
- **Intensive month** (790 macOS min): ₹0 GitHub public; **₹4,721** Blacksmith;
  **₹3,410** over included GitHub private; Codemagic exceeded.
- **Per complete cycle** (~25 macOS min): **₹0** public; 6 free Blacksmith
  cycles/month; ₹185 per paid Blacksmith cycle; ₹143 GitHub private Free.
- **₹200 ceiling:** 27 Blacksmith paid minutes or 35 paid GitHub-hosted
  minutes; free public capacity avoids both.
- **Fallback if free capacity is exhausted:** Codemagic free 250 min/month,
  then Bitrise Hobby, then defer macOS runs until monthly reset while
  continuing locally. No paid subscription is required to continue.

**Safeguards:** no payment method on the account; no larger runners; docs-only
pushes skip CI; manual gates for UI/matrix/release; timeouts; if Blacksmith is
ever enabled, add a **$0 blocking spend limit** first; never enable auto-renewing
trials or subscriptions.

---

## 12. Impossible (or not faithfully testable) without physical Apple hardware

1. Real-device performance, memory pressure, thermal throttling, battery.
2. 120 Hz ProMotion smoothness, touch latency, Taptic Engine haptics.
3. Camera, LiDAR, ARKit world tracking, Face ID/TrueDepth.
4. Real cellular, Wi-Fi variability, Bluetooth/MFi accessories.
5. Apple Pencil pressure, tilt, hover, handwriting feel.
6. True VoiceOver speech/gesture ergonomics and real assistive-device use
   (Switch Control, Voice Control, Braille displays).
7. Apple Watch sensors, Digital Crown feel, always-on behaviour.
8. visionOS hand/eye tracking, immersion comfort, real passthrough.
9. Apple TV remote feel and living-room ergonomics.
10. Real push notifications via APNs, Wallet, HealthKit live data, HomeKit.
11. Device/TestFlight distribution and code-signed device installs (not needed
    for SSC; simulator builds are unsigned and the judges build the project).
12. Interactive Xcode Previews, Simulator GUI, Accessibility Inspector and
    Instruments (GUI Mac conveniences; cloud jobs cover compile/tests/screenshots).

None of these is required by the SSC submission format. If your app idea
depends on one of them (e.g. Apple Pencil or ARKit), design around it or plan a
short borrowed-device validation session; do not claim simulator evidence as
device evidence.

---

## 13. How to use this repo for your real app

1. Fork/duplicate `examples/minimal-swift-project`; replace `FocusCore` with
   your domain logic and `FocusGarden` views with your UI (keep app shell thin).
2. Keep `project.yml` as source of truth; regenerate `FocusGarden.xcodeproj`
   in CI or with `xcodegen` on any Mac; the generated project is committed for
   judges.
3. Update `scripts/validate-submission.sh` scan only if you legitimately need a
   system framework; offline means no network APIs at all.
4. Push to a **public** repo, keep workflows on `xcode-27`; open PRs for builds
   and UI runs; dispatch `simulator-tests.yml` for visual checks; tag `v1.0`
   or dispatch `release-validation.yml` for the ZIP.
5. Download artifacts with `gh run download`; review `gallery.html`; submit the
   ZIP from `ssc2027-submission` on Apple's form before **Feb 28, 2027, 11:59
   p.m. PST**.

---

## 14. Bottom line

- **Capability:** Genuine Xcode 27 build, simulator unit + UI tests,
  accessibility audit, screenshots and screen recording, submission packaging
  and offline validation are all demonstrably available without owning Apple
  hardware. Verified on a real public GitHub runner, at ₹0.
- **What remains unverified:** Blacksmith live execution/eligibility for your
  specific orgs; local Swift toolchain on this laptop (cloud Windows job
  verified instead); and any physical-device behaviours listed in §12.
- **Research verdict:** The advertised "3,000 free Blacksmith minutes" do not
  survive contact with the macOS multiplier (150 macOS min/month). The
  cost-to-capability winner is a public GitHub repository on standard
  `xcode-27` runners, with local Windows logic tests and artifact-based visual
  inspection.
