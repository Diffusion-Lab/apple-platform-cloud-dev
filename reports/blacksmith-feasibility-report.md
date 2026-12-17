# Blacksmith feasibility report

**Date:** 2026-12-17 · **Verdict:** Blacksmith is **not** the primary
infrastructure. It is a useful optional overflow runner for a GitHub
organisation, but its advertised 3,000 free minutes do **not** equal 3,000
macOS minutes.

## Why

| Question | Verified answer |
| --- | --- |
| What are the 3,000 free minutes? | **3,000 x64 2-vCPU minutes per organisation per month**, converted at each runner's vCPU rate. |
| What does a macOS minute cost in that credit? | **20×** on the smallest macOS runner (M4, 6 vCPU): `1 macOS 6-vCPU minute = 20 x64 2-vCPU minutes`. Flex scheduling uses 12× (40% discount). |
| So how many free macOS minutes? | **150 macOS minutes/month** on 6 vCPU (3,000 ÷ 20); **75** on 12 vCPU; **250** with flex scheduling (wait up to 24 h, 8 h max run). |
| Hardware | Apple M4: 6 vCPU / 24 GB / 150 GB or 12 vCPU / 48 GB / 250 GB. macOS 15, 26, 27 images; macOS 27 image has Xcode 27 default; macOS 26 image has Xcode 26 default + Xcode 27 installed. |
| Who is eligible? | **GitHub organisations only**; personal repositories are not supported. Free allowance is per organisation, not per user. No credit card is documented as required for the free tier. |
| Does the free allowance expire? | Reset monthly; no rollover is documented. Treat unused minutes as lost. |
| Concurrency | Blacksmith advertises no concurrency caps on jobs/vCPUs. |
| Queue/startup | On-demand runners, no independent public macOS startup benchmark; flex jobs start within 24 h. Not measured here (no account). |
| Job timeout | Standard-runner timeout is not published; flex jobs have an 8-hour cap. Set `timeout-minutes: 30–45` explicitly in workflows. |
| Cache | GitHub `actions/cache` is transparently backed by Blacksmith's co-located cache at no extra cost; **25 GB per repository per week**, 7-day eviction. |
| Artifacts | Uploaded with GitHub `actions/upload-artifact`; stored in GitHub Actions artifact storage, not Blacksmith. Billed/limited per GitHub plan. |
| Paid rates | $0.08/min macOS 6 vCPU ($0.16 12 vCPU); flex $0.048/min. No plan fee or minimum published. |
| Student / OSS credits | No general student credit. An OSS programme exists for active public projects (examples named by Blacksmith: Celery, Ladybird, Zen, Limbo); not something to assume for a new SSC repo. |
| Can spend be capped at ₹0? | Yes: org admins can set a GitHub Actions spend limit with **"When reached: Block new work"**. Jobs already running finish and bill; blocked jobs bill nothing. Set a **$0** limit. |

## Usage scenarios (6-vCPU macOS)

| Job size | Credit per job | Jobs inside 3,000 | Free macOS minutes used | Cost of the next job |
| ---: | ---: | ---: | ---: | ---: |
| 10-minute build | 200 | **15** | 150 | $0.80 (₹74) |
| 20-minute simulator test | 400 | **7** | 140 | $1.60 (₹148) |
| 30-minute full CI run | 600 | **5** | 150 | $2.40 (₹221) |
| 60-minute debugging session | 1,200 | **2** | 120 | $4.80 (₹443) |

| Monthly profile | macOS minutes | Credit used | Blacksmith cost | Public GitHub-hosted cost |
| --- | ---: | ---: | ---: | ---: |
| Light (4 builds, 2 sim tests, 1 CI) | 110 | 2,200 | **₹0** | ₹0 |
| Moderate (8 builds, 4 sim tests, 2 CI, 1 debug) | 280 | 5,600 | **$10.40 ≈ ₹959** | ₹0 |
| Intensive (20 builds, 10 sim tests, 5 CI, 4 debug) | 790 | 15,800 | **$51.20 ≈ ₹4,721** | ₹0 |

**₹200 ceiling check:** ₹200 = US$2.17 = **27 paid 6-vCPU macOS minutes**
(45 minutes if flex and you can wait). Free 150 + paid ₹200 ≈ 177 macOS
minutes/month. A stuck simulator test or one long debug session can cross ₹200
in a single job.

## What was implemented

- Workflows default to literal `runs-on: xcode-27` on a public repo (free
  unlimited standard GitHub-hosted macOS minutes).
- `scripts/use-blacksmith.sh` rewrites the macOS jobs to
  `runs-on: blacksmith-6vcpu-macos-27` (or 12 vCPU / macOS 26);
  `scripts/use-github-hosted.sh` reverts. Literal labels are used because
  `runs-on` expressions left jobs queued in the org used for testing.
- On a Blacksmith macOS 27 runner, Xcode 27 is default, so
  `scripts/select-xcode.sh` / `inspect-xcode.sh` pass unchanged.
- Guidance: set a **$0 blocking spend limit** before the first Blacksmith job;
  keep job timeouts at 30–45 min.

## Verification status

**Configured, not executed.** No Blacksmith account or GitHub App installation
existed during this research. Hardware, labels, multipliers and free-tier rules
above come from Blacksmith's official documentation and pricing page fetched on
2026-12-17. The exact free-tier eligibility of the user's two GitHub
organisations (`Diffusion-Lab`, `mit-tech-club`) is unverified; install the
Blacksmith GitHub App on one and check its dashboard before relying on it.

## Recommendation

1. Use a **public GitHub repository** with standard `xcode-27` GitHub-hosted
   runners: verified free and unlimited for public repos; no card; executed
   successfully in this repo.
2. Keep Blacksmith as an **optional org-only bonus** (150 free macOS
   minutes/month). Never make it the main budget line, and never lift the $0
   spend block without explicit approval.

Full detail and source links: `research/blacksmith-analysis.md`; provider
comparison: `research/macos-providers.md`; arithmetic:
`python scripts/cost_model.py`.
