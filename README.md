# apple-platform-cloud-dev

**Build, test, inspect and submit a Swift Student Challenge 2027 app without owning a Mac, iPhone or Xcode — for ₹0/month.**

Canonical public repo: <https://github.com/spaxe-dev/apple-platform-cloud-dev>
(Blacksmith-compatible org mirror: <https://github.com/Diffusion-Lab/apple-platform-cloud-dev>)

This repository is a working, executed reference — not just notes. It contains
a minimal SwiftUI app (`FocusGarden`), a Foundation-only Swift package
(`FocusCore`) tested locally on Windows and in free CI, three GitHub Actions
workflows that run on free standard GitHub-hosted macOS runners
(`xcode-27`), and a submission validator that produced and verified a real
Swift Student Challenge 2027 ZIP.

## TL;DR

| Question | Answer |
| --- | --- |
| Do I need a Mac or iPhone? | No, not to build/test/submit. Xcode 27 runs on free public-repo GitHub-hosted `xcode-27` runners; the simulator covers UI tests, screenshots and accessibility audits. Physical-device gaps are listed below. |
| Do I need Blacksmith? | No. Its 3,000 free minutes are **x64 2-vCPU minutes per organisation**; macOS uses **20×**, so it is only **150 macOS minutes/month**. Optional org-only overflow is configured via `scripts/use-blacksmith.sh` and not live-verified. |
| What does it cost? | **₹0/month.** Public repo + standard runners are free/unlimited per GitHub's docs; no card, subscription or trial is used. |
| Best submission format? | A standard **Xcode app** project (`FocusGarden.xcodeproj`), not a Swift Playgrounds app playground (Swift Playgrounds doesn't run on Windows) and not a bare Swift Package (ineligible). |
| Best platform? | Universal **iPhone/iPad (iOS/iPadOS)** app: strongest headless simulator/test/screenshot path; other platforms are allowed by the 2027 rules but harder to validate. |
| How do I see the UI? | Download the `simulator-artifacts-0` artifact and open `gallery.html` (screenshots + screen-recording MP4). No remote desktop needed. |

## Verified executions (2026-12-17)

Full history, failures fixed and timings: [`reports/verification-log.md`](reports/verification-log.md).

| Check | Run | Result |
| --- | --- | --- |
| Xcode 27 runner inspection | [50156651125](https://github.com/spaxe-dev/apple-platform-cloud-dev/actions/runs/50156651125) | macOS 27.0.1 · **Xcode 27.1 (27A9275)** · Swift 6.4 · iPhone Simulator SDK 27.1 · iOS 27.0/27.1/27.2 runtimes |
| CI: Linux core tests, **Windows** core tests (Swift 6.4.1), Xcode 27 build + simulator unit tests | [50162608831](https://github.com/spaxe-dev/apple-platform-cloud-dev/actions/runs/50162608831) | **Passed in 6m21s.** Linux 9/9 tests; Windows 9/9 tests (Swift 6.4.1, x86_64-windows-msvc); Xcode 27.1 build + 2/2 simulator unit tests; logs and `.xcresult` uploaded |
| Simulator UI tests + accessibility audit + screenshots + video + gallery | [50162627043](https://github.com/spaxe-dev/apple-platform-cloud-dev/actions/runs/50162627043) | **Passed in 11m22s.** 2 UI tests, 0 failures (accessibility audit passed 33.6 s; flow passed 22.9 s); 4 PNGs + 66 KB H.264 demo video + `gallery.html` |
| Release validation + offline-clean rebuild | [50162640827](https://github.com/spaxe-dev/apple-platform-cloud-dev/actions/runs/50162640827) | **Passed in 2m24s.** `Verdict: PASS`, 18 checks, 0 warnings, 0 failures, 35 entries, 20,982 bytes, SHA-256 `6298a575…991541`; offline rebuild OK |
| Blacksmith live job | — | Not executed (no account); docs verified and config included |

## Quick start

You need: Windows, Git, GitHub CLI (`gh`), and a **public** GitHub repository.
No local Swift required for the cloud path.

```bash
# 1. Use this repo as a template / fork, or copy it
git clone https://github.com/spaxe-dev/apple-platform-cloud-dev.git
cd apple-platform-cloud-dev

# 2. Edit your app in examples/minimal-swift-project and push to your public repo
git checkout -b my-app
#  ... edit FocusCore/ and FocusGarden/ ...
git commit -am "my app" && git push -u origin my-app

# 3. Open a PR (or push to main) → CI runs automatically
gh run list --limit 5

# 4. Run simulator UI tests + screenshots + accessibility audit on demand
gh workflow run simulator-tests.yml -f device_name='iPhone 17'

# 5. Download and view the gallery
gh run list --workflow simulator-tests.yml --limit 1
gh run download <run-id> -n simulator-artifacts-0 -D artifacts/latest
start artifacts/latest/gallery.html

# 6. Package + validate the SSC 2027 ZIP
gh workflow run release-validation.yml
gh run download <run-id> -n ssc2027-submission -D artifacts/submission
```

Optional local Windows logic loop (the only part that can run without Apple
SDKs): install Swift for Windows from <https://www.swift.org/install/windows/>
(Visual Studio C++ workload required), then:

```powershell
cd examples/minimal-swift-project/FocusCore
swift test
```

The same tests are executed for you in the free `core-tests-windows` CI job.

## What runs where

| Workflow | Trigger | Jobs (all standard, free on public repo) | Artifacts |
| --- | --- | --- | --- |
| [`.github/workflows/ci.yml`](.github/workflows/ci.yml) | Code PR/push (paths-filtered), manual | `ubuntu-latest` FocusCore tests · `windows-latest` FocusCore tests (Swift 6.4.1) · `xcode-27` Xcode 27 build + simulator unit tests | `ci-macos-logs`: build/unit logs, `.xcresult` |
| [`.github/workflows/simulator-tests.yml`](.github/workflows/simulator-tests.yml) | PR on app/scripts, manual | `xcode-27`: boot iPhone 17 → build → install → launch → screenshot → UI tests (flow + accessibility audit) → logs → attachments + gallery → shutdown. Optional iPad job via `run_ipad_matrix=true` | `simulator-artifacts-0` (+ `simulator-artifacts-ipad`) |
| [`.github/workflows/release-validation.yml`](.github/workflows/release-validation.yml) | APP PR, tag `v*`, manual | `xcode-27`: Release build → stage ZIP → `validate-submission.sh` → offline-clean rebuild → upload | `ssc2027-submission`: `FocusGarden-SSC2027.zip`, built app, logs, report, SHA-256 |

Canonical workflow files live in `.github/workflows/`; identical copies in
`workflows/` are checked with `bash scripts/sync-workflows.sh --check`.

## Repository map

| Path | What it is |
| --- | --- |
| `examples/minimal-swift-project/` | `FocusCore` package + `FocusGarden` SwiftUI app, unit/UI tests, `project.yml`, README, CREDITS |
| `examples/xcode-build-workflow/`, `simulator-test-workflow/`, `screenshot-workflow/` | Focused how-tos for each CI capability |
| `scripts/inspect-macos-runner.sh` | Read-only host/hardware/Xcode/simulator report |
| `scripts/select-xcode.sh`, `scripts/inspect-xcode.sh` | Ensure Xcode ≥ 27, print SDKs, fail if too old |
| `scripts/list-simulators.sh` | List available simulators or pick a device UDID on newest iOS runtime |
| `scripts/run-simulator-tests.sh` | Full headless simulator pipeline |
| `scripts/build-gallery.py` | Curate XCUITest attachments + recording into `gallery.html` |
| `scripts/validate-submission.sh` | 18 mechanical SSC 2027 ZIP/app checks |
| `scripts/use-blacksmith.sh`, `scripts/use-github-hosted.sh` | Switch literal macOS runner labels (default `xcode-27`) |
| `scripts/cost_model.py` | Reproducible Blacksmith/GitHub arithmetic |
| `scripts/sync-workflows.sh` | Sync/check `workflows/` copies |
| `research/` | 8 deep-dive reports: providers, Blacksmith, Windows Swift, simulator testing, accessibility, visual inspection, submission rules |
| `architecture/` | Development architecture, CI architecture, testing matrix, cost model |
| `reports/` | Final report, Blacksmith feasibility report, verification log |

## Key research conclusions

- **Blacksmith:** 3,000 x64 2-vCPU min/org/month = **150 macOS 6-vCPU min**
  (250 flex; 75 on 12 vCPU). M4 6 vCPU/24 GB is the smallest macOS size.
  Org-only; no card documented for free tier; monthly reset (no rollover
  documented); unlimited concurrency; free cache 25 GB/repo/week; artifacts are
  GitHub artifacts; standard timeout not published. **₹200 buys 27 paid
  minutes.** Scenario costs: light 110 min = ₹0; moderate 280 min ≈ **₹959**;
  intensive 790 min ≈ **₹4,721**. Details: [`research/blacksmith-analysis.md`](research/blacksmith-analysis.md),
  [`reports/blacksmith-feasibility-report.md`](reports/blacksmith-feasibility-report.md).
- **Providers:** GitHub-hosted `xcode-27` on a public repo is the only
  unlimited free macOS option. Codemagic (250 M2 min/mo) and Bitrise Hobby
  (500 shared min/mo) are fallbacks. Xcode Cloud needs $99/yr membership;
  MacStadium from $109/mo (₹10,051); MacinCloud from $25/mo or $4/day (₹369);
  Scaleway from €2.64/24 h (₹260 ex VAT); AWS from $15.60/24 h (₹1,439);
  BrowserStack $39/mo. Full table: [`research/macos-providers.md`](research/macos-providers.md).
- **Windows Swift:** official toolchain + SourceKit-LSP + VS Code extension
  run Foundation-only packages and tests. Apple SDKs/SwiftUI/simulators do not
  run on Windows. Windows CI proof: Swift 6.4.1, 9/9 FocusCore tests passed.
  Details: [`research/windows-swift-development.md`](research/windows-swift-development.md).
- **Submission:** Xcode app or Swift Playgrounds app playground only; bare
  Swift packages ineligible. ZIP ≤ 500 MB; Xcode 27 / Swift Playgrounds 4.7+;
  offline; English; 3-minute experience; individual; AI use fully disclosed;
  third-party assets credited; free registered Apple developer account is
  enough; deadline **Feb 28, 2027 11:59 p.m. PST** (Mar 1, 1:29 p.m. IST).
  Details: [`research/submission-requirements.md`](research/submission-requirements.md).
- **Accessibility:** automated via `performAccessibilityAudit()` plus
  identifiers/labels/Dynamic Type/Reduce Motion; human review still needed for
  VoiceOver ergonomics and real assistive use. The audit caught a real contrast
  issue (white on system blue ≈ 4.0:1); fixed with adaptive brand colours.
  Details: [`research/accessibility-testing.md`](research/accessibility-testing.md).
- **Visual inspection:** artifact/gallery workflow (screenshots + automatic
  XCUITest screen recording + logs), not remote desktop. Details:
  [`research/visual-inspection.md`](research/visual-inspection.md).

## Cost

| Configuration | What it uses | Monthly cost |
| --- | --- | ---: |
| **Zero-cost (recommended)** | Public repo, standard GitHub-hosted runners, local/CI core tests, artifact gallery | **₹0** |
| **Optimised** | Zero-cost + optional Blacksmith org free 150 macOS min with $0 blocking spend limit; if paid overage explicitly approved, max 27 min ≈ ₹199 | **₹0–₹199.25** |
| **Fallback if free capacity exhausted** | Codemagic free 250 macOS min, then Bitrise Hobby 500 shared min, then defer macOS runs to next monthly reset while continuing locally | **₹0** |

Full cost model and safeguards: [`architecture/cost-model.md`](architecture/cost-model.md).
No paid service, card or subscription is part of this repository.

## Honest limitations

Impossible or not faithfully testable without physical Apple hardware:
real performance/thermals/battery, 120 Hz and haptics, camera/LiDAR/ARKit/Face
ID, cellular/Wi-Fi/BLE conditions, Apple Pencil pressure/tilt/hover, genuine
VoiceOver ergonomics and assistive hardware, Watch sensors, Vision Pro
gaze/hands, Apple TV remote feel, real APNs/Wallet/HealthKit integration, and
device-signed/TestFlight installs. Simulator testing is **not** equivalent to
device testing; it is sufficient for SSC judging, where judges build and run
your project themselves.

Also unverified here: Blacksmith live execution and eligibility for your
specific orgs; local Swift toolchain on this laptop (cloud Windows job was
verified instead). The org mirror's macOS jobs queued while the personal public
repo ran immediately; use the personal repo. See
[`reports/final-report.md`](reports/final-report.md) for the complete answer
and [`reports/verification-log.md`](reports/verification-log.md) for
everything that was actually executed.
