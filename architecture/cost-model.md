# Cost model

**Rates snapshot:** 2026-12-17 · **USD/INR:** 92.2136 · **EUR/INR:** 98.60
(open.er-api.com). Taxes and card/FX fees are excluded; adding them only makes
paid options worse.

Reproduce every number with `python scripts/cost_model.py` (or
`--section single|profiles|ceilings|providers`).

## 1. Recommended service costs

| Service | Monthly cost | Free allowance | Conditions |
| --- | ---: | ---: | --- |
| **GitHub-hosted standard macOS runner `xcode-27`** (public repo) | ₹0 | Verified: unlimited standard-runner minutes on public repositories | Repository must be **public**; standard runners only (not `*-large`/`*-xlarge`); 5 concurrent macOS jobs; 6-hour job limit; queue waits possible |
| **GitHub-hosted `ubuntu-latest` / `windows-latest`** (public repo) | ₹0 | Verified: unlimited standard runners on public repos | Same public-repo condition |
| **GitHub Actions artifacts & cache** | ₹0 incremental | Public-repo standard usage is not metered; retention capped by workflow (14–30 days) | Keep `.xcresult`/videos small; delete unneeded runs; no paid larger runners |
| **XcodeGen** | ₹0 | Open-source tool (MIT), installed in CI with Homebrew | Install time seconds; generated `.xcodeproj` is committed |
| **Swift toolchain on Windows** (local editing/tests) | ₹0 | Official free toolchain | Optional local install; VS C++ workload needed only for local compilation. CI proves Windows with `tryswift/setup-swift` |
| **GitHub Free plan** (no card added) | ₹0 | Private-repo included compute: $12/month (≈193.5 macOS min), 500 MB Packages/artifacts; irrelevant while the repo is public | Do not move the repo private without budgeting the included compute |
| **Blacksmith** (optional, not in default path) | ₹0 up to 150 macOS min/month | **3,000 x64 2-vCPU min per organisation** = 150 macOS 6-vCPU min (250 flex) | Org-only; install GitHub App; set **$0 blocking spend limit**. Not live-verified. |
| **Codemagic free** (fallback only) | ₹0 | 250 macOS M2 min/month, 1 parallel build, 120-min build cap | Personal account; do not enable paid overage |
| **Bitrise Hobby** (fallback only) | ₹0 | 500 shared min/month, 1 private app + unlimited public apps | Card verification required; leave PAYG off (cap would be $15 if on) |

**Everything else in `research/macos-providers.md` is outside the approved
architecture** (Xcode Cloud, MacStadium, MacinCloud, Scaleway, AWS EC2 Mac,
BrowserStack, paid Xcode Cloud/TestFlight).

## 2. The three configurations

### 1. Zero-cost configuration (recommended, default in this repository)

- Public GitHub repo, standard `xcode-27` / `ubuntu-latest` / `windows-latest`
  runners only.
- Local Windows loops: write Swift, run `FocusCore` tests via `swift test` (or
  rely on the free Windows/Linux CI jobs).
- macOS runs: `ci.yml` on code pushes/PRs; `simulator-tests.yml` on app changes
  or manual dispatch; `release-validation.yml` on tags/manual dispatch.
- Artifact-based visual inspection (`gallery.html` + screenshots + automatic
  XCTest screen recording).
- **Monthly cost: ₹0. No card, no trial, no Blacksmith.**

### 2. Optimised configuration (free allowances, optional approved paid use ≤ ₹200)

Same as zero-cost, plus, only if you explicitly approve it:

- Enable Blacksmith on the GitHub organisation with a **$0 blocking spend
  limit** first. The 150 free macOS minutes are a bonus; the free 6-vCPU M4
  runner is faster than GitHub's 3-core M1.
- If you ever lift the block, the ceiling allows at most
  **₹200 ÷ ₹7.38/min = 27 paid macOS minutes** (about US$2.17) in a month.
  Do not lift it for routine work; the public GitHub path is unlimited for ₹0.
- Alternatively (not needed) GitHub Student Developer Pack gives **GitHub Pro**
  while verified: private-repo included compute rises from $12 to $18/month
  (193 → 290 macOS minutes). It does not add anything to the public-repo
  allowance, which is already unlimited.
- **Monthly cost: ₹0 normally; hard maximum ₹199.25 (27 Blacksmith minutes) if
  paid overage is explicitly approved.**

### 3. Fallback if free macOS capacity is exhausted

"Exhausted" can mean GitHub-hosted macOS queue is unusable, or you need a
private repo, or an org policy blocks public runners.

- **First fallback:** Codemagic personal free plan, **250 macOS M2
  minutes/month**. Run only the release build + simulator test there (two
  jobs), keep `FocusCore` tests on local Windows/Linux. 250 minutes supports
  ~10 full cycles of 25 minutes. Do not enable billing.
- **Second fallback:** Bitrise Hobby, **500 shared minutes/month** (card
  verification required to unlock; leave pay-as-you-go off). Fewer macOS
  minutes than Codemagic but useful for a second free pool.
- **Deferral fallback:** free allowances reset monthly (Codemagic on the 1st;
  GitHub monthly cycle; Blacksmith monthly). Until reset, continue all code
  and logic work locally (Windows `swift test`), write essays/documentation,
  and queue release validation for the next cycle. No paid subscription is
  needed to keep making progress.
- **Emergency one-off:** a single Scaleway M1 24-hour block costs €2.64
  (₹260 ex VAT) — **over the ₹200 ceiling, so not approved** as-is. A
  friend's Mac for an hour is free but not part of this architecture.

## 3. Monthly estimates by usage level

Jobs are macOS minutes. Public GitHub-hosted standard runners cost ₹0
regardless of minutes, so these profiles only determine wall-clock and whether
Blacksmith's 150-minute allowance would survive.

| Profile | Monthly macOS usage (estimate) | GitHub public repo | Blacksmith (150 min free) | GitHub private Free ($12 incl.) | Codemagic free (250 min) |
| --- | --- | ---: | ---: | ---: | ---: |
| **Light** — 4 builds (10 min), 2 simulator runs (20 min), 1 CI (30 min) | 110 min | ₹0 | ₹0 (credit 2,200/3,000) | ₹0 ($6.82 < $12) | ₹0 (110/250) |
| **Moderate** — 8 builds, 4 simulator runs, 2 CI, 1 long debug (60 min) | 280 min | ₹0 | **$10.40 ≈ ₹959** (130 min over) | **$5.36 ≈ ₹494** over included $12 | ₹0 (30 min left) |
| **Intensive** — 20 builds, 10 simulator runs, 5 CI, 4 debug sessions | 790 min | ₹0 | **$51.20 ≈ ₹4,721** | **$36.98 ≈ ₹3,410** over included | **Not free** (540 min over; paid would exceed budget) |
| **Realistic solo SSC build** (our pattern: ~3 PR runs/day × 10 active days + release runs) | 150–250 min | ₹0 | likely **exceeded** | ₹0–₹150 depending on plan | ₹0 up to 250 min |

### Complete development cycle (one change → verified ZIP)

Definition: edit locally, push → CI build + unit tests on macOS (~5 min) +
simulator UI/screenshot run (~12 min) + release validation (~8 min) ≈ **25
macOS minutes**.

| Platform | Cost per cycle | Cycles inside free allowance |
| --- | ---: | ---: |
| GitHub public repo (`xcode-27`) | **₹0** | Unlimited |
| Blacksmith free (150 min/month) | ₹0 inside allowance | **6 cycles/month** |
| Blacksmith paid beyond 150 min | $2.00 ≈ ₹185 | 1 cycle, nearly all of ₹200 |
| GitHub private Free | $1.55 ≈ ₹143 after $12 included | ~7.7 cycles within $12 |
| GitHub Pro via Student Pack | $0 until $18 included used | ~11.6 cycles |
| Codemagic free (250 min) | ₹0 | ~10 cycles |
| Xcode Cloud (25 h with $99/year) | ₹760/month equivalent (₹9,129/yr) | Many hours, but membership breaks ₹200 ceiling |

## 4. Hard spending safeguards (apply these)

1. **No payment method on the GitHub account/organisation** is the simplest
   guarantee: public-repo standard runners do not need one. If a card exists,
   set Billing → budgets/spending alerts and avoid private repos/larger runners.
2. **If Blacksmith is enabled:** immediately add Spend limit → **$0** with
   "When reached: Block new work". Do not add a card unless you approve paid
   overage in advance; keep `timeout-minutes` on every job (30–45).
3. **Do not enable Codemagic/Bitrise billing**, Xcode Cloud, Apple Developer
   Program membership (not required to submit), device clouds, or any trial
   that auto-renews. One-time purchases need explicit approval.
4. **Run expensive work only when needed:** docs-only pushes skip CI (paths
   filter); UI tests only on app/script changes or manual dispatch; iPad matrix
   only via manual dispatch; `workflow_dispatch` for release packaging.
5. **Never use larger GitHub runners** (`macos-*-large`, `*-xlarge`): they are
   billed even on public repositories.
6. **Keep artifacts modest:** retention 14 days for CI/simulator runs, 30 days
   for submission; the `simulator.logarchive` is opt-in (`COLLECT_LOGARCHIVE=1`).
7. **Review monthly usage** at <https://github.com/settings/billing> (or org
   billing) and in Blacksmith's usage dashboard if used. Re-run
   `python scripts/cost_model.py` if rates change.

## 5. Answer to "what will this cost?"

**₹0/month.** The entire verified pipeline — Linux + Windows core tests, Xcode
27 build, iOS simulator unit tests, UI tests, screenshots, accessibility audit,
gallery, release ZIP validation and offline-clean rebuild — runs on standard
GitHub-hosted runners in a public repository. Blacksmith is not needed; its
advertised 3,000 minutes equal only 150 macOS minutes and paid overage would
blow through ₹200 in about 27 minutes.
