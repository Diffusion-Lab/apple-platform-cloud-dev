# Screenshot and visual-inspection workflow example

Canonical files:
[`.github/workflows/simulator-tests.yml`](../../.github/workflows/simulator-tests.yml),
[`scripts/run-simulator-tests.sh`](../../scripts/run-simulator-tests.sh),
[`scripts/build-gallery.py`](../../scripts/build-gallery.py).

## How images and video are produced

| Source | How | Produced by |
| --- | --- | --- |
| Host-side home screenshot | `xcrun simctl io "$UDID" screenshot screenshots/simctl-home.png` after `simctl launch` + 3 s | `run-simulator-tests.sh` |
| Named UI-state screenshots | `XCTAttachment(screenshot: app.screenshot())`, `lifetime = .keepAlways`, names `01-home-idle`, `02-home-bloom-earned`, `03-garden-one-bloom` | `FocusGardenUITests` |
| Failure diagnostics | Automatic XCTest App Screenshot, Element Screenshot and "Complete Issue Description" text when an audit fails | XCTest on failure (raw files kept in `xcattachments/`, excluded from gallery) |
| Screen recording | `xcrun simctl io "$UDID" recordVideo --codec h264 --force screenshots/simctl-home.mp4` runs during launch/screenshot; stopped with SIGINT. (XCUITest separately attaches a `Screen Recording …mp4` only when a UI test fails.) | `run-simulator-tests.sh` |
| Curated gallery | `scripts/build-gallery.py` reads `manifest.json`, keeps successful named PNGs + host screenshot + recordings, ignores automatic failure diagnostics, copies media with stable names, writes `gallery.html` | Python 3 step in the pipeline |

An optional explicit `xcrun simctl io "$UDID" recordVideo --codec=h264 demo.mp4`
can be added around any `simctl` interaction (start in background, stop with
`kill -INT`); for UI-test runs the automatic XCTest screen recording already
covers motion.

## Viewing on Windows

```bash
gh run list --repo spaxe-dev/apple-platform-cloud-dev --workflow simulator-tests.yml --limit 5
gh run download <run-id> --repo spaxe-dev/apple-platform-cloud-dev \
  -n simulator-artifacts-0 -D artifacts/latest
start artifacts/latest/gallery.html
```

`gallery.html` uses relative paths (`screenshots/gallery/...`) and works
offline in Edge/Chrome/Firefox. It shows a responsive grid with captions and a
"Screen recordings" section with inline `<video controls>` players. The raw
`xcattachments/` folder remains available for raw failure diagnostics.

## What the gallery contains in the verified run

- `screenshots/gallery/00-simctl-home.png` — home screen captured outside XCTest
- `screenshots/gallery/01-home-idle.png`
- `screenshots/gallery/02-home-bloom-earned.png`
- `screenshots/gallery/03-garden-one-bloom.png`
- `screenshots/gallery/videos/00-simctl-home.mp4` — explicit demo clip

The run's artifact also contains `logs/simulator-app.log`,
`build.log`, `ui-tests.log`, `result-bundles/*.xcresult` and `gallery.html`.

## Adding regression comparison (optional)

Out of the box screenshots are evidence, not pass/fail gates (exact pixels
change across Xcode/runtime/font versions). To add a baseline gate:

1. Pin the runner label, device name, runtime and appearance.
2. Commit reference PNGs produced by the same runner/image.
3. Add a tolerance-based diff step (for example Pillow/NumPy or a snapshot
   testing package during development) that fails above a percentage threshold
   and uploads reference/actual/diff images.
4. Regenerate baselines from a manual-dispatch "update baselines" job only.

## Cost

Screenshots, recordings, `.xcresult` and gallery generation add no metered cost
on a public repo. On Blacksmith the whole simulator run counts against the 150
free macOS minutes/month at 20× credit per minute.
