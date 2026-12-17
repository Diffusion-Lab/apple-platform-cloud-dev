# Remote visual inspection (seeing the app from Windows)

**Research date:** 2026-12-17
**Constraint:** ephemeral GitHub-hosted macOS runners, no Apple device, ₹0 budget.

## 1. Recommendation

Use an **artifact-based visual inspection loop**, not a remote desktop:

1. Push code / open a PR / dispatch `simulator-tests.yml`.
2. The workflow boots a simulator, installs and launches the app, captures a
   host-side screenshot with `xcrun simctl io … screenshot`, runs XCUITests that
   attach named screenshots (`01-home-idle`, `02-home-bloom-earned`,
   `03-garden-one-bloom`), collects simulator logs, exports the `.xcresult`
   attachments and builds `artifacts/simulator/gallery.html`.
3. Download the artifact from the run (browser or `gh run download`) and open
   `gallery.html` locally in any browser on Windows. Inspect the screenshots,
   compare with previous runs, and read `logs/ui-tests.log` if something looks
   wrong.
4. For motion/animation or a 3-minute walkthrough, the pipeline records a short
   `.mp4` with `xcrun simctl io <udid> recordVideo --codec h264 --force
   screenshots/simctl-home.mp4` during launch/screenshot and includes it in
   `gallery.html` as `videos/00-simctl-home.mp4`.

This gives full-resolution, repeatable visual evidence for ₹0, works with
ephemeral VMs, and leaves a reviewable artifact trail on every run. A remote
desktop only adds live interaction, which is rarely needed for an app this
small and costs either a paid Mac desktop or a custom self-hosted runner.

## 2. Option comparison

| Method | Works on ephemeral GitHub-hosted macOS? | Works on Blacksmith? | Cost | Verdict |
| --- | --- | --- | --- | --- |
| `simctl io screenshot` upload as artifact (host-side) | **Yes** — implemented | Yes (same image) | ₹0 on public repo | **Use** |
| XCUITest `XCTAttachment` screenshots exported with `xcresulttool` (named, multi-screen) | **Yes** — implemented | Yes | ₹0 | **Use** |
| `simctl io recordVideo` (explicit launch clip) + XCTest failure recording | **Yes** — implemented; verified video artifact in `gallery.html` | Yes | ₹0 | **Use for motion/failure diagnosis** |
| Static HTML gallery (`gallery.html`) with local browser viewing | **Yes** — agent builds gallery; human opens locally | Yes | ₹0 | **Use** |
| Xcode `.xcresult` upload (attachments, test logs, activity logs) | **Yes** | Yes | ₹0 (keep retention short) | **Use** |
| GitHub Actions job summary with embedded images | Markdown summary can list screenshot filenames; inline images would need a public URL (artifact URLs require login). Not implemented beyond counts/links. | Same | ₹0 | Optional: publish gallery to GitHub Pages if you want one-click viewing |
| Direct interactive SSH into a running job | **No** — GitHub-hosted runners have no user SSH access | **Yes, opt-in**: Blacksmith SSH access is free, enabled by an org admin, and only the triggering user (`_gh_ssh`-style debug step) can connect. Not a general remote desktop. | ₹0 with free minutes; uses job minutes while connected | Debug only; not needed for visual checks |
| VNC / remote desktop to the macOS runner | **No** — GitHub-hosted runners do not expose a desktop/VNC endpoint | **No** — Blacksmith exposes SSH and observability, not VNC | — | Not an option on CI |
| Persistent cloud Mac desktop (MacinCloud, MacStadium, Scaleway) | N/A | N/A | MacinCloud PAYG $4/day ≈ ₹369 (over ₹200); Managed $25/mo ≈ ₹2,305; MacStadium $109/mo ≈ ₹10,051; Scaleway €2.64/24 h ≈ ₹260 ex VAT | Only if you later need interactive Xcode/Accessibility Inspector; outside budget |
| Temporary real-device cloud (BrowserStack App Live) | N/A | N/A | $39/mo (₹3,596); 30-min free trial | Not required; outside budget |
| Local SwiftUI preview on Windows | **No** | No | — | Impossible without Apple SDKs |

## 3. How to fetch and view the artifacts

After a `simulator-tests.yml` run (PR, manual dispatch, or a `workflow_dispatch`
on `main`):

```bash
# List recent runs
gh run list --repo Diffusion-Lab/apple-platform-cloud-dev --limit 10

# Download the artifact from a specific run into a local folder
gh run download <run-id> --repo Diffusion-Lab/apple-platform-cloud-dev \
  -n simulator-artifacts-0 -D artifacts/latest

# Open the gallery in the default browser
start artifacts/latest/gallery.html
```

The artifact layout produced by `scripts/run-simulator-tests.sh` is:

```
artifacts/simulator/
  gallery.html                    ← open this in a browser
  screenshots/
    simctl-home.png               ← host-side screenshot after simctl launch
    simctl-home.mp4               ← explicit simctl recordVideo demo clip
    gallery/00-simctl-home.png
    gallery/01-home-idle.png      ← exported XCUITest attachments, stable names
    gallery/02-home-bloom-earned.png
    gallery/03-garden-one-bloom.png
    gallery/videos/00-simctl-home.mp4
    xcattachments/                ← raw xcresulttool export + manifest.json
  logs/
    build.log / build.err
    ui-tests.log / ui-tests.err
    simulator-app.log
    simulator.logarchive/
    xcresult-export.log
  result-bundles/
    build.xcresult
    ui-tests.xcresult
```

- `gallery.html` is self-contained (relative image paths, works offline in
  Chrome/Edge/Firefox on Windows). It shows attachment names and uses a
  responsive grid; it adapts to light/dark system preference.
- The `.xcresult` bundles open in Xcode on a Mac if you ever need the full test
  activity log; on Windows, the extracted text logs are usually enough.
- Artifact retention is 14 days for simulator runs and 30 days for the
  submission ZIP; download the submission and screenshots you want to keep.
- Artifact names: `simulator-artifacts-0` for the primary iPhone job,
  `simulator-artifacts-ipad` for the optional iPad job, `ci-macos-logs` for the
  build/unit job, `ssc2027-submission` for the release package.

## 4. Real-time vs asynchronous inspection

| Need | Best option |
| --- | --- |
| "What does the home screen look like after my change?" | Artifact screenshots + gallery (minutes) |
| "Did the animation jump / did the progress ring animate?" | Screen recording artifact (`simctl io recordVideo`) or short screen recording in a manual-dispatch workflow; inspect locally |
| "Why did this UI test fail?" | `.xcresult` + `ui-tests.log` + failure screenshots exported automatically by XCUITest |
| "I want to tap around the app myself live" | Simulator GUI requires a Mac desktop. An ephemeral GitHub runner cannot be VNC'd. Use a borrowed Mac or a persistent Mac desktop for a short session only if absolutely needed (outside approved budget). |
| "I want Apple's Accessibility Inspector or Instruments" | Needs GUI Xcode on a Mac; not available on GitHub-hosted runners. Use XCUITest audit for CI and schedule a manual Mac session only if necessary. |

## 5. If you later need a live remote Mac (not recommended within budget)

- **MacinCloud Pay-As-You-Go:** physical Mac mini M1/M2/M4, remote desktop, no
  admin/root on cheap plans, from $1/hour or $4/day (prepaid; credits expire
  after 60 inactive days). Smallest realistic doorway is a 25-hour pack ≈ $25
  (₹2,305) or a $4 day (₹369) — both exceed the ₹200 monthly ceiling.
- **Scaleway Apple Silicon:** dedicated Mac mini in Paris, €0.11/h M1 with a
  24-hour minimum (€2.64 ≈ ₹260 ex VAT) — useful for a one-off interactive
  session, still over the ceiling; requires Linux/console setup (VNC).
- **MacStadium:** dedicated Mac mini M4 16 GB at $149/mo (₹13,740) — only
  sensible for a team needing persistent Mac capacity.
- **Blacksmith SSH:** free opt-in on a running org job. If you use Blacksmith,
  you can add a debug step that keeps the job alive (for example a bounded
  `sleep` allowed by `timeout-minutes`) and SSH in to run `xcrun simctl io`
  manually. This is a debugging convenience, not a visual-inspection strategy;
  it burns 20× free credit per minute.

**Do not** enable auto-renewing paid desktops, device clouds, or "trial"
subscriptions to inspect UI. The artifact loop above is reproducible and free.
