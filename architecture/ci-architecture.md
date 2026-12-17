# CI architecture

**Research date:** 2026-12-17
**Canonical workflow files:** `.github/workflows/ci.yml`,
`.github/workflows/simulator-tests.yml`,
`.github/workflows/release-validation.yml`
(copies under `workflows/` are kept identical by `scripts/sync-workflows.sh`).

## 1. Design principles

1. **Free by construction.** Every job uses a standard GitHub-hosted runner
   label (`ubuntu-latest` or `xcode-27`). There are no larger-runner labels, no
   paid actions, no third-party services, no credentials beyond the automatic
   `GITHUB_TOKEN` (read-only `contents` permission).
2. **Cheap work first.** Pure Swift tests run on Linux in under a minute. The
   macOS job does only what needs Apple SDKs. Docs-only changes do not trigger
   `ci.yml` (paths filter); simulator UI tests trigger only when the app or
   scripts change.
3. **One macOS build, many consumers.** `build-for-testing` compiles the app
   and both test bundles once; `test-without-building -xctestrun` runs unit
   tests and UI tests without recompiling.
4. **Manual gates for expensive work.** Full UI suite, iPad matrix, and release
   packaging are available via `workflow_dispatch`; `simulator-tests.yml` is
   also PR-triggered for app changes because on a public repo standard macOS
   minutes are free (the real cost is wall-clock queue time).
5. **Observability by artifact.** Logs, `.xcresult` bundles, screenshots,
   gallery and simulator logs are uploaded with `if: always()` so failures are
   diagnosable without re-running.
6. **Provider-agnostic runner selection via a script, not an expression.**
   All macOS jobs use the literal label `runs-on: xcode-27` (GitHub-hosted,
   free on public repos). To switch an organisation to Blacksmith, run
   `bash scripts/use-blacksmith.sh` (rewrites the literal labels to
   `blacksmith-6vcpu-macos-27`); revert with `bash scripts/use-github-hosted.sh`.
   We deliberately avoid `runs-on: ${{ vars.X || 'xcode-27' }}`: jobs using a
   `vars` expression in `runs-on` stayed queued indefinitely in our org tests
   while identical literal-label jobs started immediately (see
   `reports/verification-log.md`).

## 2. Workflow 1 — `ci.yml` (build + unit tests)

**Triggers:** `pull_request` and `push` to `main` limited to
`examples/minimal-swift-project/**`, `scripts/**`, `.github/workflows/ci.yml`;
plus `workflow_dispatch`. Concurrency group `ci-<workflow>-<ref>` with
`cancel-in-progress: true` so a new push cancels an obsolete run.

### Job `core-tests` — `ubuntu-latest`, timeout 10 min

1. Checkout (`actions/checkout@v7`).
2. `swift --version`.
3. `swift test --parallel` in `examples/minimal-swift-project/FocusCore`.

This is the fast, platform-independent logic signal. `ubuntu-latest` ships a
Swift toolchain; the job completed successfully in the executed run.

### Job `xcode-build` — `xcode-27` (or Blacksmith via `use-blacksmith.sh`), timeout 30 min

| Step | Command / action | Purpose |
| --- | --- | --- |
| Checkout | `actions/checkout@v7` | Source |
| Inspect runner | `bash scripts/inspect-macos-runner.sh` | Record OS, CPU, RAM, disk, preinstalled Xcode/Swift, simulator runtimes, image version in the log |
| Select Xcode | `bash scripts/select-xcode.sh` | If the active `DEVELOPER_DIR` is older than 27, switch to the newest installed Xcode ≥ 27. On `xcode-27` the default is already 27.x so it is a no-op |
| Verify Xcode | `bash scripts/inspect-xcode.sh` | Fail unless `xcodebuild -version` major ≥ `REQUIRE_XCODE_MAJOR` (literal env `"27"` in all workflows); print SDKs, simulator SDK, runtimes; write a summary |
| Cache | `actions/cache@v6` paths `~/.cache/org.swift.swiftpm`, `~/Library/Caches/org.swift.swiftpm`, `FocusCore/.build`; key `${{ runner.os }}-swiftpm-${{ hashFiles('.../FocusCore/Package.swift') }}` | Speeds up SwiftPM resolution and core rebuilds. On Blacksmith this transparently uses its co-located cache (25 GB free per repo/week). Local package means low cache value today; the wiring is ready for dependencies |
| Install XcodeGen | `brew install xcodegen` only if `command -v xcodegen` fails | Homebrew is preinstalled on macOS runners; the project generator is not. XcodeGen is a build tool, not shipped in the app |
| Generate project | `xcodegen generate --spec project.yml` in `$APP_DIR` | Produces `FocusGarden.xcodeproj` from the committed spec |
| Resolve packages | `xcodebuild -resolvePackageDependencies -project FocusGarden.xcodeproj -scheme FocusGarden -clonedSourcePackagesDirPath "$RUNNER_TEMP/SourcePackages"` | Explicit resolution step; fails fast if the local package path is wrong |
| Pick simulator | `bash scripts/list-simulators.sh --pick 'iPhone 17'` → step output `udid` | Deterministic destination on the newest runtime |
| Build | `xcodebuild build-for-testing -project FocusGarden.xcodeproj -scheme FocusGarden -configuration Debug -destination "platform=iOS Simulator,id=$UDID" -derivedDataPath "$RUNNER_TEMP/DerivedData" -resultBundlePath artifacts/ci/result-bundles/build.xcresult CODE_SIGNING_ALLOWED=NO`, stdout/stderr teed to `build.log` / `build.err` | Compiles app + test bundles; captures compiler diagnostics. A summary step counts `warning:` and `error:` lines into `$GITHUB_STEP_SUMMARY` |
| Unit tests | `xcodebuild test-without-building -xctestrun <file> -destination "platform=iOS Simulator,id=$UDID" -only-testing:FocusGardenTests -resultBundlePath artifacts/ci/result-bundles/unit-tests.xcresult` | Runs `GardenStoreTests` in the simulator without rebuilding |
| Upload | `actions/upload-artifact@v7`, `if: always()`, name `ci-macos-logs`, path `artifacts/ci`, retention 14 days | Build logs, unit-test logs, `.xcresult` bundles |
| Shutdown | `xcrun simctl shutdown all` with `if: always()` | No stray simulators |

No Xcode archive, code signing certificate, provisioning profile or Apple ID is
needed for simulator builds; `CODE_SIGNING_ALLOWED=NO` keeps it that way.

## 3. Workflow 2 — `simulator-tests.yml` (UI tests + screenshots)

**Triggers:** `pull_request` on `examples/minimal-swift-project/**`,
`scripts/**`, `.github/workflows/simulator-tests.yml`; `workflow_dispatch`
inputs:

| Input | Default | Meaning |
| --- | --- | --- |
| `device_name` | `iPhone 17` | Passed as `DEVICE_NAME` to the pipeline |
| `skip_ui_tests` | `'0'` | `1` = boot/build/install/launch/screenshot only |
| `run_ipad_matrix` | `false` | Adds a second macOS job on `iPad Pro 11-inch (M5)` |

**Job `simulator-ui` — `xcode-27`, timeout 45 min**

1. Checkout.
2. Inspect runner, select Xcode 27, verify Xcode (scripts above).
3. Install XcodeGen if absent.
4. `xcodegen generate`.
5. `bash scripts/run-simulator-tests.sh` with env
   `ARTIFACTS_DIR=artifacts/simulator`, `DERIVED_DATA=$GITHUB_WORKSPACE/.derived-data/iPhone`,
   `DEVICE_NAME`, `SKIP_UI_TESTS`:
   - discover simulator UDID on newest iOS runtime;
   - `simctl boot` + `bootstatus -b`;
   - `build-for-testing` (one build for app, unit and UI bundles);
   - `simctl install`, `simctl launch`, delay, `simctl io screenshot`, `simctl terminate`;
   - `test-without-building -only-testing:FocusGardenUITests`: functional flow,
     three named screenshot attachments, accessibility audit on Home and Garden;
   - collect `simctl spawn … log show` + `log collect` (`.logarchive`);
   - `xcresulttool export attachments` and generate `gallery.html` via
     `scripts/build-gallery.py`;
   - write a short job summary;
   - exit trap always `simctl shutdown "$UDID"`.
6. Upload artifact `simulator-artifacts-${{ strategy.job-index }}` with
   `if: always()`, retention 14 days.
7. `simctl shutdown all` with `if: always()`.

**Job `simulator-ipad`** — same steps with `DEVICE_NAME='iPad Pro 11-inch (M5)'`
and artifact `simulator-artifacts-ipad`; only runs on manual dispatch when
`run_ipad_matrix` is true. This is a second concurrent macOS job (Free plan
limit is 5); keep it off by default.

Why this is safe for cost: this workflow never runs paid runners; the extra
iPad job only runs when a human explicitly dispatches it.

## 4. Workflow 3 — `release-validation.yml` (submission package)

**Triggers:** `pull_request` limited to app sources, `validate-submission.sh`
and the workflow file; `push` of tags `v*`; `workflow_dispatch`. Concurrency
does not cancel in progress (a release validation should finish).

**Job `package-and-validate` — `xcode-27`, timeout 40 min**

1. Checkout; select/verify Xcode 27 (no runner inspection step here to keep
   logs focused).
2. Install XcodeGen if absent; `xcodegen generate`.
3. **Release simulator build:**
   `xcodebuild build -configuration Release -destination 'generic/platform=iOS Simulator' -derivedDataPath "$RUNNER_TEMP/ReleaseDerivedData" CODE_SIGNING_ALLOWED=NO`.
4. **Stage:**
   - `rsync` the app project folder to `$RUNNER_TEMP/submission/FocusGarden/FocusGarden/`
     excluding `.build`, `DerivedData`, `xcuserdata`, `*.xcresult`, `.DS_Store`;
   - `rsync` `FocusCore/` to `$RUNNER_TEMP/submission/FocusGarden/FocusCore/`
     excluding `.build`;
   - copy `examples/minimal-swift-project/README.md` and `CREDITS.md` to the
     staging root;
   - `zip -r -X` the `FocusGarden/` directory to
     `artifacts/submission/FocusGarden-SSC2027.zip` (no resource forks, no
     `__MACOSX`);
   - copy the built `Release-iphonesimulator/FocusGarden.app` to
     `artifacts/submission/built-app/`;
   - write `SHA256SUMS.txt`.
5. **Validate:** `bash scripts/validate-submission.sh --zip
   artifacts/submission/FocusGarden-SSC2027.zip --app "$APP_PATH" --report
   artifacts/submission/validation-report.txt`. The script checks size ≤ 500 MB,
   ZIP integrity, forbidden entries, presence of `.xcodeproj`/app playground and
   Swift sources, shared schemes, remote Swift package references, networking
   APIs/http(s) literals in Swift sources (comment-stripped scan), app
   Info.plist lint, Mach-O executable, architectures.
6. **Offline-clean rebuild:** unzip the submission into a fresh directory and
   run `xcodebuild build-for-testing` with a fresh DerivedData and
   `-disableAutomaticPackageResolution`. Because the runner has no cached
   SourcePackages for this build, a remote package dependency would fail here;
   success proves the ZIP alone builds.
7. Append the validation report and SHA-256 to `$GITHUB_STEP_SUMMARY`;
   upload `ssc2027-submission` artifact (ZIP, built app, logs, report, hash)
   with `if: always()`, retention 30 days.
8. `simctl shutdown all` with `if: always()`.

The workflow does not create GitHub Releases, tag commits, or publish to any
registry. Download the artifact and upload the ZIP to Apple's form yourself
during the submission window.

## 5. Caching and performance notes

- **SwiftPM / Core cache:** `actions/cache@v6` keyed on `Package.swift`.
  `FocusCore` currently has zero external dependencies, so builds are already
  fast; the cache is mostly future-proofing. `restore-keys` allows partial hits.
- **XcodeGen:** installing via Homebrew each run takes seconds; it is not
  cached. If it becomes slow, cache the `xcodegen` binary or check it into a
  tools directory.
- **DerivedData:** deliberately not cached across runs. Xcode build caches are
  large, version-sensitive and can hide stale-artifact problems; a clean build
  of this small app is fast. Within a single run, build once and use
  `test-without-building`.
- **Build logs:** `xcodebuild` is teed to logs; the workflow counts warning and
  error lines. Consider `xcbeautify` (preinstalled on the runner) only for
  human-readable logs; parsing plain `warning:`/`error:` lines is simpler.
- **macOS queue:** GitHub documents that macOS jobs may wait at peak times.
  Our first verified run waited roughly 5–10 minutes before starting. This is
  wall-clock, not money; leave buffer before deadlines.

## 6. Failure handling and debugging

| Failure | Where to look | Typical fix |
| --- | --- | --- |
| `inspect-xcode.sh` fails | Step log | Wrong runner label (e.g. `macos-latest` had Xcode 26.6 only at research time); use `xcode-27` |
| `xcodegen` cannot find package | Generate log | `path` in `project.yml` is relative to the spec directory: `../FocusCore` |
| Swift compile error | `ci-macos-logs/result-bundles/build.xcresult` or uploaded log | Reproduce logic in `FocusCore` with local Swift; fix UI code from compiler diagnostic line |
| Unit test failure | `ci-macos-logs/logs/unit-tests.log` + `unit-tests.xcresult` | Run the same test logic in `FocusCore` locally if possible; inspect simulator log |
| UI test failure | `ui-tests.log`, failure screenshots in `xcattachments`, `simulator-app.log` | Increase wait timeouts only as last resort; fix identifiers/state; prefer deterministic test flags |
| Screenshot export fails | `logs/xcresult-export.log` | `xcresulttool export attachments` syntax depends on Xcode; check `xcrun xcresulttool export attachments --help` on the runner; host-side `simctl-home.png` still exists |
| Submission validation failure | `validation-report.txt` | Fix the exact failing check (size, remote package, network API, junk files) |
| Offline rebuild failure | `logs/offline-rebuild.log` | A source path escaped the staging folder or a remote dependency remains; fix staging/project |
| Artifacts missing | Workflow run → Artifacts | Check that the run reached the upload step; `if: always()` uploads even after failures, unless the job was cancelled before upload |

## 7. Reproducing this setup in your own account

1. Create a **public** GitHub repository (organisation or personal; Blacksmith
   needs an organisation, GitHub-hosted free macOS does not).
2. Push this repository to `main`. Edit `examples/minimal-swift-project` for
   your app, or copy the workflows and `scripts/` into your own project and
   update `APP_DIR`, `CORE_DIR`, scheme/bundle ID/device names.
3. In **Settings → Actions → General**, allow GitHub Actions. No secrets are
   required. Workflow permissions: read-only `contents` is enough.
4. Optional: add repository variables **Settings → Variables → Actions**:
   - no variables are required with the default GitHub-hosted setup. For
     Blacksmith (org only), install the GitHub App, set a **$0 blocking spend
     limit**, then run `bash scripts/use-blacksmith.sh` and commit the
     rewritten workflow labels. Revert with `scripts/use-github-hosted.sh`.
5. Run **Actions → CI → Run workflow** once to verify the toolchain, then open
   a PR or dispatch Simulator UI tests.
6. For releases: `git tag v1.0 && git push origin v1.0` or dispatch **Release
   validation**; download the `ssc2027-submission` artifact.
7. Set GitHub **budgeting/spending alerts** (Billing → budgets) if your
   account has a payment method, so accidental private-repo or larger-runner
   usage cannot exceed your tolerance. With a public repo and standard labels
   there is no metered charge to alert on.

## 8. Explicit non-goals

- No self-hosted runners, no macOS VMs on Windows, no Hackintosh, no remote
  desktop subscriptions.
- No Xcode Cloud (requires paid Apple Developer Program and Xcode configuration).
- No iOS code signing, TestFlight or App Store deployment: the Swift Student
  Challenge judges the project offline; signing is unnecessary and would need
  paid membership/certificates.
- No paid larger runners (`macos-26-large`, `xcode-27-xlarge`, etc.) — they are
  billed even on public repos.
