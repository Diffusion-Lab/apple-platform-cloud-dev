# Accessibility testing without a device

**Research date:** 2026-12-17

iOS accessibility is two problems: (1) does the app expose correct,
well-described elements and adapt to system settings, and (2) is the resulting
assistive experience usable by a person? CI can test much of (1) automatically.
(2) still needs a human — ideally with a real device and VoiceOver — and no
claim in this repository pretends otherwise.

## 1. What is automated in this repository

`FocusGardenUITests.testAccessibilityAudit()` launches the app with the same
`-uiTesting` configuration as the functional UI test and runs Apple's built-in
XCUITest accessibility audit on two screens:

```swift
let app = XCUIApplication()
app.launchArguments = ["-uiTesting"]
app.launch()
XCTAssertTrue(app.buttons["startFocusButton"].waitForExistence(timeout: 15))
try app.performAccessibilityAudit()          // Home screen

app.descendants(matching: .any)["openGardenButton"].tap()
XCTAssertTrue(app.staticTexts["gardenCountLabel"].waitForExistence(timeout: 5))
try app.performAccessibilityAudit()          // Garden screen
```

`performAccessibilityAudit()` is XCUITest's built-in heuristic audit (iOS 17+ /
Xcode 15+; Xcode 27 here). It reports issues in categories that include
contrast, Dynamic Type clipping/adaptation, hit region size, text clipped,
element detection and whether elements have sufficient descriptions. A failing
audit fails the job and the `.xcresult` contains the details. You can restrict
or customise checks with `performAccessibilityAudit(for:)` or a handler closure
that receives each issue (return `true` to ignore it, for example to record a
known false positive with a comment); this example runs the default set with no
suppression so that regressions are visible.

The `simulator-tests.yml` workflow also uploads screenshots so layout and text
truncation can be inspected visually, and the job summary reports the pass/fail
status. The exact audit result from the executed run is recorded in
`reports/verification-log.md`.

### Limits of the automated audit

- It is a **heuristic**: passing it does not mean the app is accessible.
- It cannot judge whether a label is *meaningful* ("Button" passes; "Start a
  ten minute focus session" is better).
- It does not listen to VoiceOver speech, test rotor gestures, or understand
  reading order in a complex custom layout.
- It cannot test real assistive hardware (Switch Control, Braille displays,
  Voice Control pronunciation, head tracking).
- Dynamic Type checks run at the current content size category; run an
  additional pass with an accessibility-size launch argument (see §4) to catch
  clipping at the largest sizes.
- Contrast checks are heuristic and may miss text over gradients/images.

## 2. Accessibility metadata: what to write and how to test it

The example app demonstrates the main APIs:

| Technique | Where in FocusGarden | Why |
| --- | --- | --- |
| Semantic text styles (`.largeTitle`, `.headline`, `.body`, `.callout`) and no fixed font sizes | `HomeView`, `GardenView` | Text scales with Dynamic Type; layout uses flexible `VStack`/`ScrollView` |
| `.accessibilityLabel(...)` on the timer text and progress ring value | `HomeView` timer and ring | VoiceOver hears "Time remaining 24:59" and a percentage instead of a cryptic glyph |
| `.accessibilityIdentifier(...)` on interactive elements | `startFocusButton`, `openGardenButton`, `gardenCountLabel` | Stable hooks for XCUITest; identifiers are not spoken |
| `.accessibilityElement(children: .combine)` + label on a bloom row | `GardenView.bloomRow` | One coherent announcement ("Focus bloom, 25 minutes, 17 Dec 2026…") instead of four fragments |
| `.accessibilityHidden(true)` on decorative SF Symbol | `GardenView` flower icon | Avoids "camera macro" noise; the text carries the meaning |
| `.accessibilityAddTraits(.isHeader)` on screen titles/counts | `HomeView`, `GardenView` | Lets VoiceOver rotor jump to headings |
| `.accessibilityValue(...)` on the progress ring | `HomeView` | Conveys progress without forcing the user to read the ring |
| System colours (`.primary`, `.secondary` at sufficient size, system button styles) | Both views | Automatic light/dark adaptation and contrast; the audit still verifies |
| `@Environment(\.accessibilityReduceMotion)` disables the ring animation | `HomeView` | Respects Reduce Motion |
| Minimum 44×44 pt targets via `.controlSize(.large)` and full-width buttons | Both views | Meets hit-region heuristics; the audit checks |

Assertions in `testFocusFlowNavigationAndScreenshots` also confirm that the
identifier-bearing elements are reachable and that state changes are reflected
in visible text (`gardenCountLabel == "1 bloom"`). Add explicit label
assertions for critical controls as the app grows, for example:

```swift
XCTAssertEqual(app.buttons["startFocusButton"].label, "Start focus")
```

## 3. Dynamic Type, Reduce Motion, contrast and dark mode in CI

### Dynamic Type

- Write UI with semantic text styles and avoid fixed-height containers that
  clip when text grows. `ScrollView` + wrapping `Text` is the default in this
  example.
- Run the UI test at an accessibility size by adding launch arguments:

  ```swift
  app.launchArguments += [
      "-UIPreferredContentSizeCategoryName",
      "UICTContentSizeCategoryAccessibilityXXXL"
  ]
  ```

  Capture the same screenshots and run `performAccessibilityAudit()`; the
  audit's Dynamic Type checks and the screenshots reveal clipped labels.
- A matrix of `UICTContentSizeCategoryL` and
  `UICTContentSizeCategoryAccessibilityXXXL` is cheap on a public repo; keep the
  default PR run to one size and dispatch the large-size run when UI changes.

### Reduce Motion

- Code should read `@Environment(\.accessibilityReduceMotion)` (SwiftUI) or
  `UIAccessibility.isReduceMotionEnabled` and replace large motion with a fade
  or no animation. `HomeView` passes `nil` to `.animation(...)` when Reduce
  Motion is on.
- Automating the **system toggle** inside a headless CI simulator is less
  reliable than testing the code path: pass a test-only launch argument that
  forces the reduced-motion branch, or set the simulator accessibility
  preference where the runtime supports it (check `xcrun simctl ui --help`).
  Inspect a screen recording to confirm the animation is gone. Do not claim
  this was verified on a device unless it was.

### Contrast and dark appearance

- Prefer system foreground/background colours and system button styles; avoid
  light-grey text on white and colour-only status indicators.
- `xcrun simctl ui <udid> appearance dark` switches the simulator to dark mode.
  Add a dark-mode UI test run (same test, different simulator setting) and keep
  screenshots for review.
- The built-in audit flags contrast candidates; also review screenshots by eye.

## 4. What still requires human review (and sometimes hardware)

| Check | Automated? | What is needed |
| --- | --- | --- |
| Labels/hints/traits present; controls reachable | **Yes** — XCUITest queries + `performAccessibilityAudit()` | Simulator |
| Dynamic Type at largest sizes, text clipping | **Partly** — audit + screenshots at accessibility sizes | Simulator; human to judge layout quality |
| Contrast, hit regions, element descriptions | **Heuristic** — audit | Screenshots + human check of colours/images |
| Reduce Motion honours setting | **Code path testable**; system toggle best manual | Simulator or device |
| VoiceOver reading order, pronunciation, rotor navigation, gesture conflicts | **No** | Real device strongly preferred; VoiceOver + Accessibility Inspector on a Mac; human listening |
| Whether labels are clear, concise, localised, and contextual | **No** | Human usability testing |
| Switch Control, Voice Control, Full Keyboard Access, assistive touch | **No** | Device + assistive setup |
| Captions/audio/haptic alternatives for motion, sound, haptics | **No** | Design review + device for haptics/audio |
| Cognitive load, 3-minute discoverability, error recovery | **No** | Human playtest |
| Real-world low vision / motor impairment use | **No** | Testing with people who use these features |

### Using Accessibility Inspector

Xcode's Accessibility Inspector (on macOS) can inspect a running simulator or
device, run its own audits, show the accessibility tree, test Dynamic Type and
contrast, and simulate VoiceOver output. It requires a GUI macOS session and
Xcode. On ephemeral GitHub-hosted runners there is no interactive desktop, so
Accessibility Inspector cannot be driven as part of the PR pipeline; the
XCUITest audit is the automatable substitute. If you later use a persistent Mac
(friend's Mac, or a service like MacinCloud/Scaleway for a short session within
budget constraints), schedule a manual Accessibility Inspector pass before
submission and record the findings — but treat it as a nice-to-have, not a
requirement for competing.

## 5. Practical accessibility test plan for SSC

1. **Every PR:** `FocusGardenUITests` runs the functional flow, screenshot
   capture and `performAccessibilityAudit()` on Home and Garden.
2. **Before merging UI work:** download the gallery, check large-text layout
   manually, and verify labels on any new control.
3. **Weekly / before release (manual dispatch):** run an iPad matrix job,
   a Dynamic Type accessibility-size run, and a dark-appearance run; save
   screenshots for comparison.
4. **Before submission (human, 30–60 min):** on a borrowed Mac/iPhone if
   available, enable VoiceOver and complete the 3-minute experience without
   sight; test with the largest text size; test Reduce Motion; verify all
   interactive elements are reachable. If no device is available, do the
   VoiceOver-less checks (audit + screenshots + code review) and note the
   remaining risk.
5. **In the app itself:** make the first screen usable with one obvious
   high-contrast action, avoid colour-only meaning, keep text plain English,
   and never require sign-in or network (also an SSC rule).

The automated audit is a floor, not a ceiling.
