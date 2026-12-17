# Local Swift development on Windows

**Research date:** 2026-12-17
**Machine inspected:** Windows 11, `D:\Projects\ssc`, no `swift` on PATH, WinGet
available, no Visual Studio C++ workload installed at the time of writing.

## 1. What Apple and Swift.org actually support on Windows

Swift.org ships an official Windows toolchain (x86_64 and arm64) and classifies
Windows as a **Tier 1 platform and toolchain host**: the compiler, Swift Package
Manager and SourceKit-LSP all run natively on Windows 10 or later. The official
VS Code Swift extension is supported on Windows and adds completion, go-to
definition, diagnostics, debugging and test discovery via SourceKit-LSP.

Official installation path (PowerShell, from <https://www.swift.org/install/windows/>):

```powershell
winget install --id Microsoft.VisualStudio.2022.Community --exact --force --custom "--add Microsoft.VisualStudio.Component.Windows11SDK.22621 --add Microsoft.VisualStudio.Component.VC.Tools.x86.x64 --add Microsoft.VisualStudio.Component.VC.Tools.ARM64" --source winget
winget install --id Swift.Toolchain -e --source winget
# open a new terminal
swift --version
swift package --version
```

Then install Visual Studio Code and the `swiftlang.swift-vscode` extension from
the Marketplace. The extension automatically detects the installed toolchain
(or use **Swift: Select Toolchain...**).

> **What this buys you:** the Swift language, the standard library, Foundation,
> SwiftPM, command-line tools and cross-platform packages. It does **not**
> install Xcode, Apple SDKs, SwiftUI, UIKit, Combine, the iOS simulator or any
> Apple framework. VS Code cannot build an iOS app on Windows.

The toolchain was deliberately **not installed on this Windows laptop during
the research** (the Visual Studio C++ workload is a multi-gigabyte install).
That is a convenience, not a blocker: `examples/minimal-swift-project/FocusCore`
is a Foundation-only package. The repository's CI proves the Windows path on a
real Windows host: the `core-tests-windows` job runs on `windows-latest`,
installs Swift **6.4.1** with the verified `tryswift/setup-swift@v1.3.0` action
(`windows-minimal: true`), and runs `swift test --parallel`. In the executed CI
run it compiled with target `x86_64-unknown-windows-msvc` and passed all 9
tests; the job took about 2 minutes 16 seconds including toolchain download.
The identical `swift test` command works on this laptop once the toolchain
above is installed.

## 2. Capability matrix

### A. Fully supported locally on Windows

| Capability | How | Verified / source |
| --- | --- | --- |
| Write and edit Swift | VS Code + Swift extension | Swift.org Windows install guide; Swift extension supports Windows |
| Code completion, diagnostics, go-to-definition, rename | SourceKit-LSP bundled with the toolchain | Swift.org Tier 1 statement; VS Code Swift docs |
| Build Swift packages | `swift build` | SwiftPM runs natively on Windows |
| Run unit tests for platform-independent code | `swift test` (XCTest on Windows) | SwiftPM test support on Windows; used by `FocusCore` |
| Manage dependencies | `swift package resolve`, `Package.swift` | SwiftPM |
| Debug packages / tests | VS Code Swift extension debug and test support | Swift.org install guide |
| Formatting / linting | `swift format` (swift-format), compiler warnings, `-warnings-as-errors` | swift.org toolchain; verify flags on your installed Swift version |
| Business logic, models, parsers, algorithms, file/JSON work | Foundation + Swift standard library | `FocusCore` in this repo imports only Foundation |
| Git, GitHub CLI, AI agents | Normal Windows tooling | This repo was built this way |

### B. Possible with workarounds

| Goal | Workaround | Limits |
| --- | --- | --- |
| Type SwiftUI/UIKit code on Windows | Edit `.swift` files as text in VS Code; let cloud CI compile | No Apple-framework completion, diagnostics or previews locally; every compile error costs a CI round trip |
| Get editor intelligence for the app target | Keep business rules in a local Swift package (the `FocusCore` pattern); the app target is a thin SwiftUI shell | The app target itself still cannot be indexed without the Apple SDK |
| Catch Swift 6 concurrency and logic bugs before cloud | Test logic in `FocusCore` on Windows; mirror pure helpers there | UI-bound actors, `@MainActor` view models and Combine code cannot compile on Windows |
| Preview UI without Apple hardware | Cloud simulator screenshots and screen recordings (this repo's `simulator-tests.yml`) | Not live; each inspection is a CI run or a downloaded artifact |
| Look at an interface while designing | HTML/Figma/SwiftUI sketch outside the repo | Not a real render of SwiftUI; do not confuse it with a simulator preview |
| Community SwiftUI-on-Windows projects | Experimental open-source reimplementations exist | Not Apple's implementation, no API or rendering parity, cannot validate an iOS submission; do not depend on them |

### C. Requires macOS and Apple SDKs (cloud macOS runner or a Mac)

- Compiling a SwiftUI/UIKit/Combine app target, asset catalogs, entitlements,
  Info.plist generation and Xcode project builds (`xcodebuild`).
- iOS/iPadOS/macOS/tvOS/watchOS/visionOS SDKs, SwiftUI previews, Xcode
  Previews, Interface Builder, Instruments, Accessibility Inspector.
- iOS Simulator runtime, `simctl`, CoreSimulator, installing/launching apps in
  a simulator, `XCUITest`, `performAccessibilityAudit()`, simulator screenshots
  and screen recordings.
- Code signing, provisioning profiles, device deployment, TestFlight and App
  Store Connect uploads (also need Apple account/membership for distribution).
- `Swift Playgrounds` (iPadOS/macOS app) and the Swift Playgrounds 4.7 app
  playground format used as an alternative SSC submission.

### D. Requires physical Apple hardware (cannot be done faithfully in CI)

| Capability | Why a simulator/CI is not equivalent |
| --- | --- |
| Real-device performance, memory pressure, thermal throttling, battery | Simulator runs on Mac-class CPU with unlimited "battery"; no thermal state |
| 120 Hz ProMotion smoothness, real touch latency, haptics | Simulator renders to a virtual display and cannot produce Taptic Engine feedback |
| Camera, LiDAR, ARKit world tracking, TrueDepth/Face ID | Simulator has no real camera/LiDAR; Face ID can only be simulated |
| Cellular data, real Wi-Fi conditions, Bluetooth accessories | Simulator uses the Mac's network; no real radio or accessory pairing |
| Apple Pencil pressure, tilt, hover, handwriting feel | Simulator substitutes a mouse/trackpad; PencilKit can be exercised but not its hardware feel |
| Real VoiceOver speech/gesture ergonomics, Switch Control, real-assistive-device use | Accessibility metadata and audits can be automated; the human listening/gesture experience cannot |
| Watch sensors (heart rate, blood oxygen, Digital Crown feel, always-on) | watchOS simulator has no sensors and a different interaction model |
| visionOS hand/eye tracking, immersion comfort, real-world passthrough | Simulator uses mouse/keyboard gaze emulation; no real spatial tracking or comfort signal |
| Apple TV remote feel and living-room ergonomics | tvOS simulator remote is a software surrogate |
| Push notifications delivered through APNs, Wallet, HealthKit live data, HomeKit accessories | Simulators can fake some flows but not the real system/device integration |

## 3. Verified local project split

`examples/minimal-swift-project` is organised around what Windows can and
cannot do:

```
FocusCore/                       ← platform-independent Swift package
  Package.swift
  Sources/FocusCore/FocusSession.swift
  Tests/FocusCoreTests/FocusSessionTests.swift
FocusGarden/                     ← thin SwiftUI app, built only in cloud macOS
  project.yml
  FocusGarden/Sources/...
  FocusGarden/Tests/...          ← simulator-side unit tests
  FocusGarden/UITests/...        ← XCUITest, screenshots, accessibility audit
```

- `FocusCore` has **no SwiftUI, UIKit, Combine, CoreGraphics or Apple-only
  imports** — only `Foundation`. Its tests (`9` test methods) cover timer state
  transitions, progress clamping, pause/resume, bloom calculation and Codable
  persistence.
- The SwiftUI layer is a thin shell (`GardenStore`, `HomeView`, `GardenView`)
  whose logic is simple by design so cloud-only iteration stays cheap.
- The fast CI job `core-tests` runs `swift test --parallel` in `FocusCore` on
  `ubuntu-latest` (Swift preinstalled, free, finishes in well under a minute).
- The `core-tests-windows` job runs the same tests on `windows-latest` with
  Swift 6.4.1 (verified: 9 tests passed, `x86_64-unknown-windows-msvc`).
  Local Windows `swift test` is the same command once the toolchain is installed.

## 4. Common myths to avoid

| Myth | Reality |
| --- | --- |
| "Install Swift on Windows and you can build iOS apps." | You can build **Windows** Swift packages; Apple SDKs and Xcode exist only on macOS. |
| "Swift Playgrounds runs on Windows / through a browser." | No official Windows version. Swift Playgrounds is an iPadOS/macOS app; the 4.7 app playground format is not a Windows workflow. |
| "VS Code with the Swift extension can open an `.xcodeproj` and run an iOS simulator." | The extension gives language support via SourceKit-LSP and can run packages/tests; it does not provide Xcode build settings, Apple SDKs, signing or a simulator. |
| "Hackintosh, a macOS VM on Windows, or a copied SDK can replace a Mac." | Unsolicited/unreliable, violates Apple's software licence terms and will not reproduce the Xcode 27 + simulator environment. Not recommended or supported here. |
| "Wine / Darling / an iOS emulator can run Xcode." | Not a supported or trustworthy build/test path for a real submission. |
| "A cloud Mac desktop is required to write SwiftUI." | Writing is fine anywhere; **compilation, simulator runs and screenshots** need macOS. Cloud CI runners do that headlessly and cheaply. |
| "A plain Swift Package is a valid SSC submission." | Apple explicitly excludes command-line tools and packages; you need an Xcode **app** project or an app playground built with Swift Playground. |

## 5. Practical local workflow

1. **Inner loop (seconds, ₹0, offline):** edit `FocusCore`, run `swift test` on
   Windows; use SourceKit-LSP diagnostics in VS Code. Keep as much logic,
   state, parsing and persistence as possible in `FocusCore`.
2. **Outer loop (minutes, ₹0, cloud):** push a branch/PR. The public repo runs
   `ci.yml` on `xcode-27`: build with Xcode 27, run simulator unit tests,
   upload logs. For UI/screenshot work, dispatch `simulator-tests.yml` or open a
   PR touching the app.
3. **Inspection:** download the `simulator-artifacts-*` artifact from the run
   and open `gallery.html` locally; no remote desktop needed.
4. **Release:** run `release-validation.yml` (or tag `v*`) to produce and
   validate `FocusGarden-SSC2027.zip`.

This keeps the only Windows-hostile code (SwiftUI views) small and keeps the
expensive macOS minutes for things Windows genuinely cannot do.
