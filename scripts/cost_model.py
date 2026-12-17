#!/usr/bin/env python3
"""Reproducible cost calculations for the SSC 2027 cloud macOS infrastructure.

Rates were read from vendor pages on 2026-12-17. The script only does arithmetic
on those published numbers; it does not call any billing API.
"""
from __future__ import annotations

import argparse

USD_INR = 92.2136          # open.er-api.com, 2026-12-17
EUR_INR = USD_INR / 0.935267  # 1 EUR = 1/0.935267 USD
INR_BUDGET = 200.0

BS_FREE_X64_2VCPU_MIN = 3000
BS_MACOS_MULT = 20          # 1 macOS 6 vCPU minute = 20 x64 2 vCPU minutes
BS_MACOS_RATE = 0.08        # USD per minute, 6 vCPU M4
BS_MACOS_12VCPU_RATE = 0.16
BS_FLEX_MACOS_RATE = 0.048
BS_FLEX_MULT = 12           # 60% of 20

GH_MACOS_RATE = 0.062
GH_FREE_COMPUTE_USD = 12.0
GH_PRO_COMPUTE_USD = 18.0


def inr(usd: float) -> float:
    return usd * USD_INR


def blacksmith_single_job_table() -> None:
    print("== Blacksmith: single job sizes against the 3,000 free credit ==")
    print(f"{'Job':>8} {'x64 credit':>11} {'Jobs free/mo':>13} {'Free macOS min':>15} "
          f"{'Credit left':>12} {'Next job paid USD':>18} {'Next job INR':>14}")
    for minutes in (10, 20, 30, 60):
        credit = minutes * BS_MACOS_MULT
        jobs = BS_FREE_X64_2VCPU_MIN // credit
        used = jobs * credit
        paid_usd = minutes * BS_MACOS_RATE
        print(f"{minutes:>6}m {credit:>11} {jobs:>13} {jobs * minutes:>15} "
              f"{BS_FREE_X64_2VCPU_MIN - used:>12} {paid_usd:>18.2f} {inr(paid_usd):>14.0f}")


def blacksmith_profiles() -> None:
    print("\n== Blacksmith: realistic monthly profiles ==")
    profiles = {
        "Light": [(10, 4), (20, 2), (30, 1)],
        "Moderate": [(10, 8), (20, 4), (30, 2), (60, 1)],
        "Intensive": [(10, 20), (20, 10), (30, 5), (60, 4)],
    }
    print(f"{'Profile':<10} {'macOS min':>10} {'Credit used':>12} {'Free?':>7} "
          f"{'Paid USD':>9} {'Paid INR':>10} {'GitHub public':>14} {'GH private Free':>16}")
    for name, jobs in profiles.items():
        minutes = sum(m * count for m, count in jobs)
        credit = minutes * BS_MACOS_MULT
        paid_usd = max(0, minutes - BS_FREE_X64_2VCPU_MIN // BS_MACOS_MULT) * BS_MACOS_RATE
        gh_private = max(0.0, minutes * GH_MACOS_RATE - GH_FREE_COMPUTE_USD)
        print(f"{name:<10} {minutes:>10} {credit:>12} {str(paid_usd == 0):>7} "
              f"{paid_usd:>9.2f} {inr(paid_usd):>10.0f} {'Rs 0':>14} {inr(gh_private):>16.0f}")


def ceilings() -> None:
    print("\n== What the Rs 200 ceiling buys on paid macOS compute ==")
    budget_usd = INR_BUDGET / USD_INR
    print(f"Rs {INR_BUDGET:.0f} = ${budget_usd:.2f} at {USD_INR:.4f} INR/USD")
    print(f"Blacksmith 6 vCPU paid minutes:   {budget_usd / BS_MACOS_RATE:.1f} min (${budget_usd/BS_MACOS_RATE*BS_MACOS_RATE:.2f})")
    print(f"Blacksmith 6 vCPU flex minutes:   {budget_usd / BS_FLEX_MACOS_RATE:.1f} min")
    print(f"Blacksmith 12 vCPU paid minutes:  {budget_usd / BS_MACOS_12VCPU_RATE:.1f} min")
    print(f"GitHub-hosted macOS minutes:      {budget_usd / GH_MACOS_RATE:.1f} min (private repo overage)")
    print(f"GitHub Free included compute:     {GH_FREE_COMPUTE_USD / GH_MACOS_RATE:.1f} macOS min (${GH_FREE_COMPUTE_USD})")
    print(f"GitHub Pro included compute:      {GH_PRO_COMPUTE_USD / GH_MACOS_RATE:.1f} macOS min (${GH_PRO_COMPUTE_USD})")
    print(f"Blacksmith flex free minutes:     {BS_FREE_X64_2VCPU_MIN / BS_FLEX_MULT:.1f} min/mo")


def provider_table() -> None:
    print("\n== Provider monthly cost anchors (converted, taxes excluded) ==")
    rows = [
        ("GitHub-hosted public repo (xcode-27)", 0.0, "Free & unlimited for standard runners"),
        ("Blacksmith free credit (macOS 6 vCPU)", 0.0, "150 macOS min/mo, org only"),
        ("Blacksmith M4 6 vCPU after free", 0.08 * 60 * 730, "$0.08/min, 730 h example"),
        ("Codemagic free (M2)", 0.0, "250 macOS min/mo personal account"),
        ("Bitrise Hobby", 0.0, "500 shared min/mo, card verification"),
        ("Xcode Cloud (25 h incl. with ADP)", 99.0, "$99/yr membership, 25 h/mo included"),
        ("MacStadium M2.S 8 GB", 109.0, "dedicated Mac mini, monthly"),
        ("MacStadium M4.S 16 GB", 149.0, "dedicated Mac mini, monthly"),
        ("MacinCloud Managed (from)", 25.0, "shared Mac, limited days; PAYG $4/day"),
        ("Scaleway M1-M 24 h minimum", 0.11 * 24 / 0.935267, "EUR 2.64 ex VAT for 24 h"),
        ("Scaleway M4-S 24 h minimum", 0.22 * 24 / 0.935267, "EUR 5.28 ex VAT for 24 h"),
        ("AWS mac2.metal 24 h minimum", 15.60, "$0.65/h x 24 h"),
        ("AWS mac-m4.metal 24 h minimum", 29.52, "$1.23/h x 24 h"),
        ("BrowserStack App Live Individual", 39.0, "annual billing, real devices"),
    ]
    print(f"{'Service':<40} {'USD/mo':>9} {'INR/mo':>9}  Notes")
    for name, usd, note in rows:
        print(f"{name:<40} {usd:>9.2f} {inr(usd):>9.0f}  {note}")


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--section", choices=["all", "single", "profiles", "ceilings", "providers"], default="all")
    args = parser.parse_args()
    if args.section in ("all", "single"):
        blacksmith_single_job_table()
    if args.section in ("all", "profiles"):
        blacksmith_profiles()
    if args.section in ("all", "ceilings"):
        ceilings()
    if args.section in ("all", "providers"):
        provider_table()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
