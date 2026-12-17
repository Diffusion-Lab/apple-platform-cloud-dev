# macOS provider comparison

**Research date:** 2026-12-17
**Constraints:** Windows-only developer, no Apple hardware, ₹0 preferred,
₹200/month hard ceiling, GitHub Actions acceptable, no paid subscriptions.

All USD figures are converted at **₹92.2136/USD** and EUR at **₹98.60/EUR**
(open.er-api.com, 2026-12-17). Prices exclude taxes and payment-network fees;
taxes can only make paid options more expensive.

## 1. Verdict

| Rank | Option | Why |
| ---: | --- | --- |
| 1 | **GitHub-hosted standard macOS runners in a public repository** (`xcode-27`) | Free and unlimited according to GitHub's billing docs; real Xcode 27 image with iOS 27 simulators; zero setup beyond a public repo; no card; works with the workflows in this repository. |
| 2 | Codemagic free personal plan (fallback only) | 250 free macOS M2 minutes/month, Xcode 27 capable, but much less capacity and a separate CI system to maintain. |
| 3 | Bitrise Hobby (fallback only) | 500 shared Linux/macOS minutes/month, card verification required, separate CI platform. |
| 4 | **Blacksmith** (optional overflow, org only) | Excellent M4 6-vCPU/24 GB hardware and caching, but only 150 free macOS minutes/month; paid usage explodes past the ₹200 ceiling. |
| — | Xcode Cloud | 25 compute hours/month included only with a paid Apple Developer Program membership ($99/year ≈ ₹9,129/year; listed at ₹8,700/year in India). Over budget and configured from Xcode. |
| — | MacStadium, MacinCloud, Scaleway, AWS EC2 Mac | Dedicated or persistent Macs from ₹260 (24-hour minimum) to ₹10,000+/month. Not needed for ephemeral CI and all exceed ₹200. |
| — | BrowserStack App Live and similar device clouds | Real-device manual testing from $39/month (₹3,596); only a 30-minute App Live trial is free. Nice-to-have, not required, over budget. |

## 2. GitHub-hosted macOS runners (recommended)

### 2.1 What you get for free

From GitHub Docs "Actions runner pricing", "Actions limits" and the
`actions/runner-images` README (fetched 2026-12-17):

- **Standard GitHub-hosted runners in public repositories are free and
  unlimited.** Larger runners are *not* free for public repos, so stay on
  standard labels such as `xcode-27`.
- macOS public standard runner: **Apple M1, 3 vCPU, 7 GB RAM, 14 GB SSD,
  arm64**. (Private repositories get the same 3-core M1/7 GB spec for macOS.)
- Workflow label **`xcode-27`** points at the macOS 27 arm64 image. The image
  README (`xcode-27-arm64`, image version 20261123.0387.2) lists:
  - macOS 27.0.1 (26A434)
  - **Xcode 27.1 as default** (27A9275), plus Xcode 27.0, 27.2 and 27.3
    Release Candidate
  - iOS 27.0, 27.1, 27.2 SDKs and simulator runtimes
  - tvOS 27.0/27.2, watchOS 27.0/27.2, visionOS 27.0/27.2 simulator runtimes
  - Simulators including iPhone 17, iPhone 17e, iPhone 18 Pro, iPhone 18 Pro
    Max, iPhone Air, iPad (A16), iPad Air 11/13-inch (M4), iPad mini (A17 Pro),
    iPad Pro 11/13-inch (M5)
- Other labels: `macos-26` currently resolves to macOS 26 arm64 (**Xcode 26.6
  default; Xcode 27 was not listed on that image at the time of research**),
  `macos-15`, `macos-26-intel`, `macos-15-intel`. Use `xcode-27`, not
  `macos-latest`, when Xcode 27 is mandatory.
- **5 concurrent macOS jobs** maximum on Free/Pro/Team plans (shared across
  standard and larger runners); standard jobs have a **6-hour** hard limit.
- macOS jobs may wait longer during high demand. In our own run the
  `macos-latest` job waited about 5.5 minutes before starting; GitHub documents
  this queue behaviour. Budget wall-clock time for it, not money.
- Public-repository standard-runner usage is free, including macOS. GitHub's
  billing docs state this explicitly; no payment method is needed for a public
  repo.

### 2.2 Private-repository cost (for comparison)

GitHub changed its Free/Pro included allowance to a **dollar amount**:

| Plan | Included compute / month | macOS minutes at $0.062/min | Notes |
| --- | ---: | ---: | --- |
| GitHub Free (private repo) | $12 | **193.5 min** | 500 MB artifact storage, 10 GB cache |
| GitHub Pro (free for verified students) | $18 | **290.3 min** | Student Developer Pack gives Pro while enrolled |
| GitHub Team | $18 | 290.3 min | Larger runners available but billed even on public repos |
| GitHub Enterprise Cloud | $300 | 4,838.7 min | Not relevant |

The Student Developer Pack gives **GitHub Pro while you are a student** (and
GitHub's education page lists 3,000 Actions minutes on private repos), but this
does not add free macOS minutes on top of the public-repo allowance — a public
repository already gets unlimited standard-runner minutes. The Student Pack is
useful for Copilot Student, Codespaces and Pro features, not for beating the
public-repo macOS allowance.

## 3. Xcode Cloud

- 25 compute hours/month included **with Apple Developer Program membership**;
  extra plans: 100 h $49.99/mo, 250 h $99.99/mo, 1,000 h $399.99/mo.
- Apple Developer Program is **$99/year** (≈ ₹9,129/year at market rate;
  the India App Store listings report ₹8,700/year). No student discount.
- Apple's "Get started with Xcode Cloud" says membership and a workflow
  configured **in Xcode** are required. Without a Mac, you cannot set it up or
  inspect results interactively.
- A 25-hour included allowance is generous, but the ₹8,700+ annual membership
  is a recurring subscription and breaks the ₹200/month ceiling immediately.
  **Not recommended.** (Winning an SSC award includes a year of Developer
  Program membership, but that arrives after judging.)

## 4. Blacksmith (optional overflow)

Full detail: `research/blacksmith-analysis.md`.

- **Hardware:** Apple M4, 6 vCPU / 24 GB / 150 GB or 12 vCPU / 48 GB / 250 GB.
  macOS 15, 26, 27 and `latest` images; macOS 27 image has Xcode 27 default.
- **Free allowance:** 3,000 x64 2-vCPU minutes per **organisation** per month
  = **150 macOS 6-vCPU minutes** (250 with flex scheduling). Personal repos
  are not supported.
- **Paid:** $0.08/min 6 vCPU, $0.16/min 12 vCPU, flex −40%.
- **Strengths:** faster M4 hardware, no concurrency caps, co-located free cache
  (25 GB/repo/week), optional SSH into running jobs for debugging.
- **Weaknesses for this budget:** 150 free macOS minutes is only ~5 full CI
  runs; paid overage is ₹7.38/min, so ₹200 buys 27 extra minutes.
- **Status in this repository:** switchable with `bash scripts/use-blacksmith.sh`
  (literal label rewrite to `blacksmith-6vcpu-macos-27`); **not executed**
  (no Blacksmith account/org app installed).

## 5. Persistent Mac providers (compared, not recommended)

| Provider | Entry price | Minimum commitment | Free allowance | Hardware / access | Why not recommended |
| --- | --- | --- | --- | --- | --- |
| **MacStadium** | M2.S 8 GB $109/mo (₹10,051); M4.S 16 GB $149/mo (₹13,740) | Monthly prepaid; no free trial | None | Dedicated Mac mini/Studio, full GUI, root access | 50× over the ₹200 ceiling; only worth it if you need a persistent Mac desktop every day |
| **MacinCloud** | Pay-as-you-go from **$1/hour or $4/day**; Managed from **$25/month**; Dedicated from $49.99/month | Prepaid hour/day packs; PAYG credits expire after 60 inactive days; 24 h trial for new managed users | No free plan | Physical Mac mini M1/M2/M4, RDP/remote desktop, no root on cheap plans | Smallest realistic pack is ~$25 (₹2,305) or $4/day (₹369/day), over ₹200; interactive desktop is convenient but not needed for CI |
| **Scaleway Apple Silicon** | M1-M **€0.11/hour** (€75/month); M4-S €0.22/hour (€149/month) | **24-hour minimum** for macOS | None | Dedicated Mac mini in Paris (PAR-1), hourly or monthly | Cheapest 24 h block is €2.64 ≈ ₹260 ex VAT, over the ₹200 ceiling; useful only if you want a short-lived real Mac desktop |
| **AWS EC2 Mac** | mac2.metal (M1) **$0.65/hour**; mac-m4.metal (M4) $1.23/hour | **24-hour Dedicated Host minimum**, billed per second after | None | Whole Mac mini on a Dedicated Host, full control | 24 h minimum $15.60 (₹1,439) for M1 or $29.52 (₹2,722) for M4; setup (VPC, SSH, macOS image, patching) is significant |
| **Xcode Cloud** | Included with $99/year Apple Developer Program | Annual membership | 25 compute h/month with membership | Managed Xcode build/test in the cloud; configured in Xcode | Recurring membership over budget; requires Xcode to configure |

**Dedicated Mac verdict:** ephemeral CI runners are sufficient for building,
unit/UI testing, screenshots and packaging. Persistent Macs only add an
interactive desktop and real hardware access; they are 10–50× more expensive
and do not improve the submission format.

## 6. Other hosted CI providers (fallback options)

| Provider | Free allowance (2026-12-17) | Hardware / Xcode | Paid rate | Notes |
| --- | --- | --- | --- | --- |
| **Codemagic** personal | **250 macOS M2 minutes/month**, reset on the 1st; 1 parallel build; 120 min build limit; 30-day artifacts | Mac mini M2; Xcode versions managed by Codemagic | $0.095/min M2, $0.114/min M4 | Free allowance was cut from 500 to 250 on 2026-12-16 because of M2 queue lengths. Uses its own `codemagic.yaml`; not a drop-in GitHub Actions runner. |
| **Bitrise Hobby** | **500 shared build minutes/month** for Linux **or macOS**; 1 private app + unlimited public apps; 1 on-prem runner | M2 Pro Medium / M4 Medium | $0.0072/min macOS Medium; PAYG capped at $15/month, off by default | Card verification required to unlock the full Hobby plan; own YAML platform. |
| **WarpBuild / Namespace / NoMac** | Some advertise trial/free usage, amounts not consistently published | M4/M5 Macs | WarpBuild ~$0.08/min, Namespace ~$0.06/min, NoMac ~$0.015/min (third-party summaries, Nov 2026) | Useful paid alternatives if GitHub-hosted capacity is unsuitable; not needed for ₹0 and rates were not verified on each vendor page. |

## 7. Cost anchor table

| Service | Monthly cost | Free allowance | Conditions |
| --- | ---: | --- | --- |
| GitHub-hosted `xcode-27` (public repo) | ₹0 | **Unlimited standard-runner minutes** | Repository must be public. Standard runners only; 5 concurrent macOS jobs; 6 h job limit. No card. |
| GitHub Free (private repo) | ₹0 up to included, then $0.062/min macOS | **$12 included compute ≈ 193.5 macOS min** | Private repo; continues billing after allowance if a payment method exists. |
| GitHub Pro via Student Pack | ₹0 while verified student | $18 included compute ≈ 290.3 macOS min (private) | Student verification; revalidate every 2 years; does not increase public-repo allowance (already unlimited). |
| Blacksmith free credit | ₹0 | **150 macOS 6-vCPU min/mo** (250 flex) | GitHub **organisation** only; 3,000 x64 2-vCPU minutes converted at 20×; set $0 blocking spend limit. |
| Blacksmith paid overage (6 vCPU macOS) | ₹7.38 per minute | — | $0.08/min; 27 min ≈ ₹200. Only for an approved org use. |
| Codemagic personal free | ₹0 | **250 macOS M2 min/mo** | Personal account, 1 parallel build, paid overage requires enabling billing. |
| Bitrise Hobby | ₹0 | **500 shared min/mo** | Card verification to unlock; PAYG off unless enabled; $15 cap if enabled. |
| Xcode Cloud 25 h | ₹760/month equivalent ($99/year) | 25 compute h/mo with membership | Paid Apple Developer Program ($99/year; India listing ₹8,700/year); configure in Xcode. |
| MacinCloud Managed | from ₹2,305/mo ($25) | None | Shared managed Mac; PAYG from $1/h (25 h prepaid) or $4/day. |
| MacStadium M2.S | ₹10,051/mo ($109) | None | Dedicated Mac mini, monthly prepaid. |
| Scaleway M1-M | ₹260 per 24 h (€2.64 ex VAT) or €75/mo | None | Hourly with 24 h minimum; Paris. |
| AWS EC2 mac2.metal | ₹1,439 per 24 h ($15.60) | None | Dedicated Host, 24 h minimum; storage/data extra. |
| BrowserStack App Live Individual | ₹3,596/mo ($39 annual) | 30-minute App Live trial | Real iOS devices; manual interactive testing, not CI. |

All paid rows are outside the approved architecture. They are listed only so
the comparison is complete.

## 8. Recommendation

Use **GitHub-hosted standard macOS runners on a public repository** as the
primary and only infrastructure. Keep **Codemagic free** (250 M2 min/month) as a
stress-test fallback if GitHub's macOS capacity is unavailable. Treat
Blacksmith as an optional org-only overflow with a $0 blocking spend limit.
Do not rent a dedicated Mac: ephemeral runners cover build, simulator tests,
screenshots and packaging, and a persistent Mac is not required by the
Swift Student Challenge submission format.
