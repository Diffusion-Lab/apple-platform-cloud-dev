# Blacksmith feasibility report (macOS runners)

**Research date:** 2026-12-17
**Question:** Can Blacksmith's advertised "3,000 free minutes per month" carry the
macOS build, simulator-test and packaging workload for a Swift Student Challenge
2027 app at ₹0/month?

**Bottom line:** No, not as the primary engine. The 3,000 free minutes are
**x64 2-vCPU minutes per organisation**, not macOS minutes. One minute on the
smallest macOS runner (Apple M4, 6 vCPU) consumes **20** of them, so the free
allowance buys **150 macOS minutes per month** (or 250 minutes with flex
scheduling). That is enough for roughly 5–15 small jobs a month, not for
day-to-day development. Blacksmith is still useful as an optional overflow
runner for an organisation, but the recommended zero-cost path is a **public
GitHub repository on standard GitHub-hosted `xcode-27` runners**, which GitHub
documents as free and unlimited.

## 1. Sources checked

| Claim | Source |
| --- | --- |
| Runner sizes, images, free-minute multipliers, concurrency | <https://docs.blacksmith.sh/blacksmith-runners/overview> |
| Organisations only; setup; cache behaviour | <https://docs.blacksmith.sh/introduction/quickstart> |
| Paid rates and add-ons | <https://www.blacksmith.sh/pricing> |
| Flex scheduling discount and 8-hour cap | <https://docs.blacksmith.sh/blacksmith-runners/flex-scheduling> |
| No concurrency caps | <https://docs.blacksmith.sh/blacksmith-runners/concurrency> |
| Cache is free; 25 GB per repo per week | <https://docs.blacksmith.sh/blacksmith-caching/dependencies-actions> |
| Spend limits can block all paid jobs at $0 | <https://docs.blacksmith.sh/blacksmith-administration/spend-limits> |
| SSH access to running jobs is opt-in and free | <https://docs.blacksmith.sh/blacksmith-observability/ssh-access> |

All were fetched on 2026-12-17. The pricing page and the runner docs disagree on
one marketing line ("less than half the cost of GitHub"); the per-minute rates
on the pricing page are the numbers used here.

## 2. macOS runner availability and hardware

Blacksmith offers macOS runners on **Apple Silicon M4 (ARM64)** in these
configurations:

| Blacksmith label | vCPU | RAM | Disk | Image |
| --- | ---: | ---: | ---: | --- |
| `blacksmith-6vcpu-macos-27` | 6 | 24 GB | 150 GB | macOS 27, Xcode 27 selected by default |
| `blacksmith-12vcpu-macos-27` | 12 | 48 GB | 250 GB | macOS 27, Xcode 27 selected by default |
| `blacksmith-6vcpu-macos-26` | 6 | 24 GB | 150 GB | macOS 26, Xcode 26 default and Xcode 27 installed |
| `blacksmith-6vcpu-macos-15` | 6 | 24 GB | 150 GB | macOS 15, older Xcode |
| `blacksmith-6vcpu-macos-latest` | 6 | 24 GB | 150 GB | Currently macOS 26 |
| `blacksmith-12vcpu-macos-latest` | 12 | 48 GB | 250 GB | Currently macOS 26 |

- The smallest macOS runner is 6 vCPU / 24 GB. There is no 2-vCPU macOS option.
- macOS images "follow the corresponding GitHub-hosted macOS runner images".
  Blacksmith states that its macOS 26 image ships Xcode 26 (default) **and
  Xcode 27**, and that macOS 27 ships Xcode 27 as default; switching is done
  with `xcode-select` or `DEVELOPER_DIR`.
- Blacksmith does not publish its own Xcode/simulator manifest for every weekly
  image rebuild. For Xcode 27 + iOS 27 simulator runtime details, rely on the
  GitHub runner image README for the same image family (see
  `research/macos-providers.md`).
- **Xcode 27.3 / 27.2** availability on the actual Blacksmith image was not
  verified from a live account. `scripts/inspect-xcode.sh` prints the truth on
  the first job.

### Regions

`us-east` (Ashburn), `us-west` (Phoenix), `eu-west` (Amsterdam), `eu-central`
(Frankfurt). There is no India region, so a student in India pays no extra
network fee for artifact transfer but may see higher artifact download latency.

## 3. Billing model — the critical part

From the "Instance Types" FAQ (quoted verbatim in substance):

> Blacksmith provides `3000 x64 2vCPU minutes` for free per month per
> organization. These minutes can be used on runners with higher vCPU counts,
> but the minutes will be consumed at a higher rate proportional to the vCPU
> count. … For billing purposes, `1 macOS 6vCPU minute = 20 x64 2vCPU minutes`.
> … the same job on a 12-vCPU runner consumes 400 x64 minutes per 10 minutes.
> Note that the smallest macOS runner size available is 6 vCPU.

Consequences:

| Fact | Value | Implication |
| --- | --- | --- |
| Free allowance | 3,000 x64 2-vCPU minutes per **organisation** per month | Not per user; cannot be stacked on a personal account |
| macOS 6-vCPU multiplier | 20× | 3,000 ÷ 20 = **150 macOS minutes/month** |
| macOS 12-vCPU multiplier | 40× | 3,000 ÷ 40 = **75 macOS minutes/month** |
| Flex scheduling multiplier | 12× (40% off) | 3,000 ÷ 12 = **250 flex macOS minutes/month**, jobs may wait up to 24 h; 8-hour max runtime |
| Paid 6-vCPU macOS rate | $0.08/min (flex $0.048/min) | ₹7.38/min at ₹92.21/USD |
| Paid 12-vCPU macOS rate | $0.16/min (flex $0.096/min) | ₹14.75/min |
| Free credit value | 3,000 × $0.004 = $12 | Free minutes are a $12 credit at list price, spent at each runner's rate |
| Linux x64 2 vCPU | $0.004/min | 3,000 Linux minutes really are 3,000 Linux minutes |
| Ubuntu ARM 2 vCPU | 0.625× | Not relevant to Xcode builds |

### 3.1 Jobs possible inside the free allowance (6-vCPU macOS)

Numbers produced by `python scripts/cost_model.py --section single`:

| Job length | Credit consumed per job | Whole jobs inside 3,000 | Free macOS minutes used | Credit left | Cost of one more job |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 10 min build | 200 | **15** | 150 | 0 | $0.80 (₹74) |
| 20 min simulator test | 400 | **7** | 140 | 200 | $1.60 (₹148) |
| 30 min full CI run | 600 | **5** | 150 | 0 | $2.40 (₹221) |
| 60 min debugging session | 1,200 | **2** | 120 | 600 | $4.80 (₹443) |

A 30-minute CI run costs more than the entire ₹200 monthly ceiling once the
free allowance is gone. The free allowance is a prototyping budget, not a
development pipeline.

### 3.2 Monthly profiles (6-vCPU macOS)

| Profile | Composition | macOS minutes | Credit used | Blacksmith cost | GitHub public repo cost |
| --- | --- | ---: | ---: | ---: | ---: |
| Light | 4 × 10 min build + 2 × 20 min sim + 1 × 30 min CI | 110 | 2,200 | **₹0** | ₹0 |
| Moderate | 8 × 10 min build + 4 × 20 min sim + 2 × 30 min CI + 1 × 60 min debug | 280 | 5,600 | **$10.40 ≈ ₹959** | ₹0 |
| Intensive | 20 × 10 min + 10 × 20 min + 5 × 30 min + 4 × 60 min debug | 790 | 15,800 | **$51.20 ≈ ₹4,721** | ₹0 |

Only the light profile fits inside the free allowance. A single bad afternoon
of debugging (60 minutes) consumes 40% of the month.

### 3.3 Does the ₹200 ceiling work with Blacksmith paid usage?

₹200 ÷ 92.2136 = **$2.17**. At the 6-vCPU macOS rate of $0.08/min that buys
**27.1 paid minutes per month** (45.2 minutes if scheduled flex and you can
wait up to 24 hours). On 12-vCPU it buys 13.6 minutes. In other words:

- Free 150 min + ₹200 paid overage ≈ **177 macOS minutes/month** on Blacksmith,
  versus unlimited standard macOS minutes on a public GitHub repo.
- If anything unexpected runs (a stuck test, a retry, a matrix), a paid
  Blacksmith setup can cross ₹200 in one job. The hard ceiling is not safely
  enforceable on a per-minute pay-as-you-go service unless spend is capped at
  zero (see below).

## 4. Free-tier eligibility, account rules, and cost controls

| Question | Verified answer | Source |
| --- | --- | --- |
| Is the 3,000-minute allowance available to my account? | Blacksmith accounts are **GitHub organisations only**; personal repositories are not supported. Your account administers two free GitHub organisations, but the Blacksmith GitHub App was not installed during this research (no Blacksmith account), so eligibility for your specific orgs is **unverified**. | Quickstart docs |
| Credit card required? | Pricing page says "No credit card required" and "Try for free" for the free allowance. | Pricing page |
| Do free minutes apply to macOS at face value? | No: converted at 20× for 6-vCPU macOS, 12× with flex. | Runner FAQ |
| Do unused free minutes roll over? | Not documented; allowance is stated "per month". Treat as **use-it-or-lose-it**. | Runner FAQ / pricing |
| Can free credits expire? | No expiry date is published beyond the monthly reset. | Pricing / docs |
| Concurrency restrictions? | None documented; Blacksmith advertises unlimited concurrent jobs/vCPUs. On-demand runners available; flex jobs can wait up to 24 h. | Concurrency docs, flex docs |
| Job timeout? | Blacksmith does not publish a standard-runner maximum. Flex jobs have an 8-hour maximum runtime (or the organisation's job timeout if shorter). GitHub-hosted jobs have a 6-hour hard limit. **Set explicit `timeout-minutes` (30–45) in every workflow.** | Flex docs |
| Runner startup/queue times | Blacksmith claims runners are provisioned on demand with no queue for Linux/Windows and macOS sizes. No independent macOS startup numbers were published. Flex jobs start within 24 h. Not measured in this research (no account). | Overview / concurrency / flex |
| Cache persistence and cost | GitHub `actions/cache@v5/6` transparently uses Blacksmith's co-located cache at no extra cost; default **25 GB per repository per week**; entries not accessed for 7 days evicted (LRU). | Cache docs |
| Artifact storage and downloads | Build logs, screenshots and `.xcresult` are uploaded with GitHub's `actions/upload-artifact`, so they live in **GitHub Actions artifact storage**, not on Blacksmith. They count against GitHub storage for private repos; public repos keep standard-runner usage free. Retention is workflow-controlled (14–30 days here). | GitHub Actions billing docs |
| Billing model | Pay-as-you-go per runner minute; no plan fee or minimum published. Enterprise is contact-sales. Add-ons: Docker layer caching $0.50/GB/mo, sticky disks $0.50/GB/mo, static IPs $100/IP/mo — none are used here. | Pricing page |
| Student / open-source credits | Startup discount and an OSS programme exist; the OSS programme is aimed at actively maintained public repos with community usage (examples named: Celery, Ladybird, Zen, Limbo). No general student free tier or student credit programme is published. | Pricing page |
| Can I guarantee ₹0 spend? | Organization admins can add a GitHub Actions spend limit with "When reached: Block new work". A **$0 limit that blocks** lets jobs run until free minutes are exhausted, then blocks new jobs before any step runs; jobs already running finish. Blocked jobs bill no minutes. This is the correct safeguard if Blacksmith is used at all. | Spend limits docs |

## 5. Blacksmith as an optional overflow runner (configuration)

The workflows default to the literal label `runs-on: xcode-27` (GitHub-hosted,
free on public repos). To switch an organisation's copy to Blacksmith:

```bash
bash scripts/use-blacksmith.sh                 # blacksmith-6vcpu-macos-27
bash scripts/use-github-hosted.sh              # revert to xcode-27
```

- We first tried `runs-on: ${{ vars.MACOS_RUNNER || 'xcode-27' }}`; jobs using
  that expression stayed queued in our org repo while identical literal-label
  jobs started immediately, so the repository uses literal labels and a small
  rewrite script instead.
- On a Blacksmith macOS 27 runner, Xcode 27 is selected by default, so
  `scripts/select-xcode.sh` and `scripts/inspect-xcode.sh` pass without changes.
- Keep `timeout-minutes` at 30–45 per job; 6-vCPU is the smallest macOS size.
- Leave flex off for PR jobs (they need to start promptly). If flex is used for
  nightly/release jobs, append `;scheduling=flex`, but remember the 24-hour
  queue and 8-hour cap.

**Verification status:** the Blacksmith path is **configured but not executed**.
The repository had no Blacksmith organisation/account installed during this
research; the labels, sizes and multipliers above are verified against
Blacksmith's documentation, not against a live Blacksmith job. The
GitHub-hosted path was executed (see `reports/verification-log.md`).

## 6. Recommendation

1. Use a **public GitHub repository** and standard `xcode-27` GitHub-hosted
   runners. GitHub's own billing docs state standard GitHub-hosted runners are
   free and unlimited on public repositories; that includes macOS standard
   runners. This gives effectively unlimited 10–45 minute macOS jobs at ₹0.
2. Do **not** rely on Blacksmith for day-to-day work: 150 macOS minutes/month
   disappears in a few CI iterations.
3. If you later need Blacksmith (e.g. an org-private repo, faster M4 hardware),
   configure the org variable, set a **$0 blocking spend limit**, and treat the
   150 free minutes as a monthly bonus — never as the budget.
