# Swift Student Challenge 2027 — technical submission requirements

**Research date:** 2026-12-17
**Primary sources:**
- <https://developer.apple.com/swift-student-challenge/eligibility/>
- <https://developer.apple.com/swift-student-challenge/policy/> (2027 Terms and Conditions)
- <https://developer.apple.com/swift-student-challenge/> (dates)

Everything below is taken from those pages unless marked as third-party
reporting. Apple can change details; re-read the pages before submitting.

## 1. Dates and eligibility

| Item | Requirement |
| --- | --- |
| Submission window | **February 8–28, 2027** (Terms: due Sunday, February 28, 2027, 11:59 p.m. PST) |
| Deadline in India (approx.) | Monday, March 1, 2027, 1:29 p.m. IST — do not rely on this conversion; submit days early |
| Age | 13+ in most regions, higher in listed countries (14+ Austria, Bulgaria, China mainland, Cyprus, Israel, Italy, Lithuania, South Korea, Spain; 15+ Czechia, France, Greece, Peru, Slovenia; 16+ Brazil, Croatia, Germany, Hungary, Ireland, Kosovo, Liechtenstein, Luxembourg, Malaysia, Netherlands, Philippines, Poland, Romania, Singapore, Slovakia) |
| Employment | Cannot be employed full time as a developer |
| Apple account | Be **registered for free** as an Apple developer **or** be an Apple Developer Program member |
| Education | Enrolled in (or recently graduated from) an accredited academic institution / official homeschool equivalent / Apple Developer Academy; **or** enrolled in a STEM organisation's educational curriculum; **or** graduated high school within 6 months and awaiting/accepted to an accredited institution |
| Awards | Up to 3 Challenge awards per person; Distinguished Winner at most once |
| Cost to enter | Free. A paid Apple Developer Program membership ($99/year) is **not** required to submit. |

The eligibility pages say the app must be created by you as an individual;
group work is not considered.

## 2. Technical submission requirements (verbatim points, summarised)

| # | Requirement | What it means in practice |
| --- | --- | --- |
| 1 | "Your submission must be an Xcode app or an app playground built with Swift Playground. It should be included in a ZIP file. **Other Xcode project types, such as command line tools and packages, aren't eligible.**" | Submit a real Xcode **application** project (`.xcodeproj` with an app target) or a Swift Playgrounds **app playground** (`.swiftpm`). A bare Swift Package (even one that builds an executable) is **not** eligible. This repo's `FocusCore` package is only a dependency *inside* the eligible `FocusGarden` Xcode app project. |
| 2 | "New for the 2027 Challenge, your app can be for **any Apple platform: iOS, iPadOS, macOS, visionOS, tvOS, or watchOS**." | Choose the platform whose build/test/demo story is strongest without hardware. See `architecture/development-architecture.md`; the recommendation is a universal **iOS/iPadOS** app. |
| 3 | "Your creation should **not rely on a network connection**, and any resources used in your app should be included locally in the ZIP file. Submissions will be judged offline." | Bundle all data/images/audio; no remote package dependencies that would need fetching; no sign-in; no server calls. `scripts/validate-submission.sh` fails on remote Swift package references and flags `URLSession` / Network / http(s) literals in Swift sources. |
| 4 | "Your **ZIP file can be up to 500 MB**." | 2027 raised the limit from 25 MB (2026) to 500 MB. Still keep it small; upload time and judge download matter. The validator enforces 500 MB by default. |
| 5 | "Your app must be **built with and run on Xcode 27 or Swift Playground 4.7, or later**. You may incorporate the use of Apple Pencil." | CI uses Xcode 27.1 on the `xcode-27` image; `scripts/inspect-xcode.sh` fails unless the active Xcode major is ≥ 27. Swift Playgrounds 4.7 is the alternative tool for app playgrounds. |
| 6 | "Create an app that can be **experienced within three minutes**." | Design a focused, self-explanatory 3-minute experience. Judging criteria: technical accomplishment, creativity of ideas, and written responses. Do not build a multi-hour tutorial or require setup. |
| 7 | "All content should be in **English**." | UI copy, bundled data and documentation in the ZIP should be English. |
| 8 | Created individually; third-party open-source code and public-domain images/sounds allowed **with credit and an explanation of why it was used**. | Keep a `CREDITS.md` inside the ZIP listing every dependency, font, image and sound, its licence and purpose. `CREDITS.md` is staged into the submission ZIP by `release-validation.yml`. |
| 9 | AI tools may assist with specific tasks "**provided that all usage is fully disclosed**"; participants must demonstrate significant individual contributions and technical understanding. | Disclose AI assistance in the essay/form as instructed. Do not claim AI-generated work as unaided; understand every line you submit. |
| 10 | "You must provide an **essay answer written by you** for all required questions on the submission form." | Write the essays yourself; they are judged. |
| 11 | Provide a **PDF, PNG or JPEG of your current class schedule or other current proof of enrollment**, with your name, organisation/school name, valid dates, plus contact information for your dean or principal. | Prepare this before the window; schedules in any language are accepted. Not part of the app ZIP — upload it on the submission form. |
| 12 | Only **one app** per person; only via developer.apple.com/swift-student-challenge/apply; no late submissions. | Plan a buffer; do not submit test entries. |
| 13 | Disqualifiers include: app does not function during judging; not built by you; plagiarism; **requires sign in**; analytics/tracking of judges; resubmitting a previous app with minimal changes. | No login screens, no third-party analytics, no network calls, no tracking SDKs. Test the exact final ZIP offline. |
| 14 | Comply with the Xcode or Swift Playground Software License Agreement; grant Apple a licence to evaluate the submission; submissions are not confidential. | Standard terms; no action needed for a normal app. |

## 3. Xcode app vs Swift Playgrounds app playground (which format to use without a Mac)

| Format | What it is | Authoring without Apple hardware | Building/validating without Apple hardware | Verdict |
| --- | --- | --- | --- | --- |
| **Xcode app** (`.xcodeproj` with an app target) | A standard Xcode project producing an `.app` for one of the six platforms | **Yes.** `project.yml` (XcodeGen) or a hand-written `project.pbxproj` can be edited in VS Code on Windows; CI generates/opens the project on macOS. The generated `.xcodeproj` is a normal Xcode project and is committed to the submission. | **Yes.** `xcodebuild` on a cloud macOS runner with Xcode 27 builds it, runs unit/UI tests in the iOS simulator, captures screenshots and packages the ZIP. | **Recommended.** Best supported cloud lifecycle; no extra device needed. |
| **App playground** (`.swiftpm` built with Swift Playgrounds 4.7) | Swift Playgrounds' app package format, opened/edited in the Swift Playgrounds app on iPad or Mac | **Impractical on Windows.** Swift Playgrounds is not available for Windows, and the app playground format is tied to the Swift Playgrounds/Xcode tooling. | Possible on a cloud Mac with Xcode 27, but you would be hand-authoring a format whose primary editor you cannot run; validation is harder. | Not recommended for a Windows-only developer. |

**Hard requirement check:** does the submission format itself require a Mac?
No. Apple asks for a **ZIP containing an Xcode app project or app playground**;
judges build and run it in Xcode 27 / Swift Playgrounds 4.7. You do not upload
a signed `.ipa`, an App Store build, a TestFlight build or a notarised `.app`.
What *does* require macOS is **authoring-adjacent validation** (compiling the
project, running the simulator, producing screenshots) — and that is exactly
what the cloud runner supplies. A paid Apple Developer Program membership is
not required to submit, only a free registered Apple developer account.

**Not eligible:** command-line tool targets, bare Swift packages, Playgrounds
`.playground` book/executable-only projects, frameworks, app extensions without
an app, Xcode playgrounds that are not apps. Our ZIP contains:
`FocusGarden/FocusGarden.xcodeproj` (app target), `FocusGarden/FocusCore/`
(local Swift package dependency), sources, tests, `README.md`, `CREDITS.md`.

## 4. What the release workflow produces

`release-validation.yml` packages:

```
FocusGarden-SSC2027.zip
└── FocusGarden/
    ├── FocusGarden/
    │   ├── FocusGarden.xcodeproj/          (normal Xcode app project)
    │   ├── FocusGarden/Sources/*.swift
    │   ├── FocusGarden/Tests/*.swift
    │   ├── FocusGarden/UITests/*.swift
    │   └── project.yml                     (XcodeGen source of truth)
    ├── FocusCore/                          (local Swift package, Foundation only)
    │   ├── Package.swift
    │   ├── Sources/FocusCore/FocusSession.swift
    │   └── Tests/FocusCoreTests/FocusSessionTests.swift
    ├── README.md
    └── CREDITS.md
```

The workflow then:

1. Validates the ZIP with `scripts/validate-submission.sh` (size ≤ 500 MB, no
   remote packages, no networking APIs in Swift sources, contains an
   `.xcodeproj`, no junk, etc.).
2. Validates the built Release simulator `.app` bundle (Info.plist lint, Mach-O
   executable, bundle metadata).
3. Unzips the archive into a fresh directory and rebuilds it with a clean
   DerivedData and `-disableAutomaticPackageResolution`, proving the ZIP alone
   is sufficient and needs no remote package downloads.
4. Uploads the ZIP, SHA-256, validation report, build logs and built simulator
   app together in the `ssc2027-submission` artifact for 30 days.

The validation script cannot prove the absence of every possible runtime
network path (it is a static scan), nor can CI reproduce Apple's exact judging
machine. Do a final manual offline check: unzip on a Mac/Mac VM or inspect with
`xcrun simctl` on the cloud job, turn off Wi-Fi on a borrowed Mac, open
`FocusGarden.xcodeproj` in Xcode 27, select an iOS simulator, and run.

## 5. Submission-day checklist

- [ ] Free Apple developer account registered, eligibility confirmed.
- [ ] Current proof of enrollment (PDF/PNG/JPEG) with name, school name and dates, plus dean/principal contact details.
- [ ] Essays written by you; AI-assistance disclosure completed accurately.
- [ ] `CREDITS.md` accurate for every third-party asset or package.
- [ ] Release ZIP built and validated by `release-validation.yml`; size verified well under 500 MB.
- [ ] Offline-clean rebuild from the unzipped archive succeeded (workflow log).
- [ ] App flow fits comfortably in three minutes; first screen explains itself; no sign-in, no network, no analytics.
- [ ] No leftover TODO/debug text; all UI copy in English; no placeholder bundle IDs in the essay screenshots.
- [ ] Accessibility audit passed and screenshots reviewed at normal and large text.
- [ ] SHA-256 recorded; one copy of the ZIP backed up offline.
- [ ] Submitted **before** Sunday, February 28, 2027, 11:59 p.m. PST (aim for Feb 20–24).
