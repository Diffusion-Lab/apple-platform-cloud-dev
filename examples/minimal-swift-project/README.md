# FocusGarden (minimal Swift Student Challenge 2027 example)

A deliberately small SwiftUI iPhone/iPad app that exercises every part of the
zero-cost cloud macOS workflow in this repository:

| Piece | Path | Purpose |
| --- | --- | --- |
| `FocusCore` | `FocusCore/` | Foundation-only Swift package (timer state machine, bloom model). Compiles and runs its unit tests on Windows, Linux and macOS. |
| `FocusGarden` app | `FocusGarden/FocusGarden/Sources/` | SwiftUI UI: home screen, progress ring, garden list, Reduce Motion support, Dynamic Type, accessibility identifiers and labels. |
| Unit tests | `FocusGarden/FocusGarden/Tests/` | `GardenStoreTests` verify timer completion, persistence and pause behaviour in the simulator. |
| UI tests | `FocusGarden/FocusGarden/UITests/` | Launch, navigation, screenshot capture and `performAccessibilityAudit()` across two screens. |
| `project.yml` | `FocusGarden/project.yml` | XcodeGen spec. The generated `FocusGarden.xcodeproj` is a normal Xcode app project; XcodeGen is only needed to regenerate it. |

## Build and test in the cloud

The repository workflows do all of this for you:

- `.github/workflows/ci.yml` builds with Xcode 27, runs `FocusGardenTests` and
  uploads compiler logs and the `.xcresult`.
- `.github/workflows/simulator-tests.yml` boots a simulator, installs and
  launches the app, captures screenshots, runs `FocusGardenUITests`, runs the
  accessibility audit, collects simulator logs and shuts the simulator down.
- `.github/workflows/release-validation.yml` produces
  `FocusGarden-SSC2027.zip`, validates it against the published submission
  rules, and rebuilds it from the unzipped archive with a clean DerivedData.

All three use the public standard GitHub-hosted `xcode-27` runner (Apple M1,
3 cores, 7 GB RAM, Xcode 27 preinstalled) at no cost. To move to Blacksmith
(optional, org only), install the Blacksmith GitHub App, set a $0 blocking
spend limit, then run `bash scripts/use-blacksmith.sh`; revert with
`bash scripts/use-github-hosted.sh`.

## Run the business-logic tests locally on Windows

Install the Swift toolchain from <https://www.swift.org/install/windows/>
(Visual Studio Build Tools + Windows SDK are required by the official
installer), then from this directory:

```powershell
cd FocusCore
swift test
```

On macOS or Linux the same command works without changes. This is the only
part of the app that runs without Apple SDKs.

## Regenerate the Xcode project

On a Mac or in CI:

```bash
brew install xcodegen
cd FocusGarden
xcodegen generate --spec project.yml
open FocusGarden.xcodeproj
```

`FocusGarden.xcodeproj` is committed so judges can open the project directly
without installing XcodeGen. The `project.yml` is the source of truth.

## Offline by design

The app makes no network requests. All state is local (`UserDefaults` for the
bloom list) and all art is an SF Symbol that ships with the OS. The submission
validator scans Swift sources for networking APIs and http(s) literals and
fails if any are found.
