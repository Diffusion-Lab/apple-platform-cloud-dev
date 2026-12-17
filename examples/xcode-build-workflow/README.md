# Xcode build workflow example

Canonical file: [`.github/workflows/ci.yml`](../../.github/workflows/ci.yml)
(identical copy in [`workflows/ci.yml`](../../workflows/ci.yml)).

## What it demonstrates

1. **Cheap first:** `FocusCore` unit tests on `ubuntu-latest` (Linux) and
   `windows-latest` (Windows, Swift 6.4.1 installed by
   `tryswift/setup-swift@v1.3.0`) before any macOS job.
2. **Real Xcode 27 build:** `xcode-build` runs on GitHub-hosted `xcode-27`
   (macOS 27, Xcode 27.1 default, iOS 27 simulators).
3. **Trust checks:** `scripts/inspect-macos-runner.sh` prints hardware/image;
   `scripts/select-xcode.sh` switches to Xcode ≥ 27 if needed;
   `scripts/inspect-xcode.sh` fails unless the active Xcode major is ≥ 27 and
   prints SDKs and simulator runtimes.
4. **Reproducible project:** `project.yml` (XcodeGen) generates
   `FocusGarden.xcodeproj`; the generated project is committed for judges.
5. **Resolve packages:** explicit `xcodebuild -resolvePackageDependencies`.
6. **Build once, test without rebuilding:**
   `xcodebuild build-for-testing` → `.xctestrun` →
   `xcodebuild test-without-building -only-testing:FocusGardenTests`.
7. **Diagnostics:** compiler output teed to `build.log` / `build.err`; warning
   and error counts are posted to the workflow step summary; `build.xcresult`
   and `unit-tests.xcresult` uploaded with `if: always()`.
8. **Cache:** SwiftPM caches and `FocusCore/.build` keyed by `Package.swift`.

## Run it

- Automatic on pull requests / pushes that touch the example, scripts or the
  workflow file (docs-only changes are skipped by the `paths` filter).
- Manual: **Actions → CI → Run workflow**.

## Inspect results

```bash
gh run list --repo spaxe-dev/apple-platform-cloud-dev --workflow ci.yml --limit 5
gh run download <run-id> --repo spaxe-dev/apple-platform-cloud-dev -n ci-macos-logs -D artifacts/ci
open artifacts/ci/result-bundles/build.xcresult   # on a Mac with Xcode
```

Artifact layout: `logs/build.log`, `logs/build.err`, `logs/unit-tests.log`,
`logs/unit-tests.err`, `result-bundles/build.xcresult`,
`result-bundles/unit-tests.xcresult`.

## Adapt to your app

Change `APP_DIR`, `CORE_DIR`, `-project`, `-scheme`, bundle ID and the default
simulator name (`iPhone 17`) in the workflow/script. Keep `runs-on: xcode-27`
literal; to use Blacksmith, run `bash scripts/use-blacksmith.sh` (and set a $0
blocking spend limit first). Never use `macos-*` larger runner labels or
`vars.*` expressions in `runs-on` (expressions left jobs queued in our org
runs; see `reports/verification-log.md`).

## Cost

₹0 on a public repository with standard runners. Blacksmith alternative would
consume 20 free-credit minutes per macOS minute (a 10-minute build = 200 of
3,000 monthly x64 minutes).
