# Recommendation: Where Mosaic ACO's Next Medicare Savings Could Come From

**To:** Mosaic CIN and Populance analytics leadership
**Prepared by:** Rutvik Merai
**Date:** December 14, 2026
**Basis:** CMS Medicare Shared Savings Program, Performance Year Financial and Quality Results, PY2022 to PY2025 (Mosaic ACO, ACO ID A5033)

*Independent portfolio analysis built only on public CMS data. It was not requested or reviewed by Henry Ford Health. All dollar figures are estimates.*

---

## The answer

**Mosaic's total cost per patient is already 2.2% below that of the 25 most similar ACOs, after adjusting for patient risk. The remaining opportunity is acute care that starts in the emergency department: more ER visits, more of those visits ending in a hospital stay, and more skilled nursing stays afterward.**

If Mosaic closed 25% to 50% of these gaps with its peers, Medicare would spend an estimated **$11.7 million to $23.4 million less per year** (1.9% to 3.9% of Mosaic's $605 million in PY2025 spending). At Mosaic's 75% sharing rate, that is about **$8.8 million to $17.5 million** for Mosaic, compared with the $25.0 million it earned in PY2025.

| Gap vs. 25 matched peers (PY2025, risk-adjusted) | Mosaic | Peer median | Difference | Higher than this share of peers |
|---|---|---|---|---|
| ER visits that end in a hospital stay, per 1,000 | 212.6 | 171.9 | +23.7% | 92% |
| Skilled nursing (SNF) stays, per 1,000 | 45.8 | 38.5 | +18.8% | 76% |
| Outpatient facility spending per patient | $4,382 | $3,822 | +14.6% | 76% |
| ER visits, per 1,000 | 666.5 | 599.2 | +11.2% | 76% |
| Hospital stays, per 1,000 | 278.4 | 252.3 | +10.4% | 84% |
| CT scans, per 1,000 | 869.7 | 801.2 | +8.5% | 76% |

Each of these six is outside the 95% confidence interval for the peer median, so none is likely to be random variation.

---

## What is already working

Mosaic's savings grew every year, from $14.3 million (2.69% savings rate) in PY2022 to $34.1 million (5.33%) in PY2025. Four results explain why its total cost is below its peers:

- **Physician and Part B spending:** $3,251 per patient vs. $3,804 for peers (14.5% lower).
- **Skilled nursing stays are shorter and cheaper:** 23 days vs. 25, and $13,499 per stay vs. $14,808 (8.8% lower).
- **MRIs:** 6.8% fewer than peers.
- **Lower cost per hospital stay:** Mosaic has 10.4% more hospital stays, yet its inpatient spending is only 1.4% higher than peers (not a significant difference).

Once patients are in care, Mosaic's care costs less than its peers'. The opportunity is in how often patients enter acute care.

---

## Where the savings would come from

The estimate uses three pathways, each covering a separate pool of Medicare dollars, so no dollar is counted twice.

| Pathway | Gap vs. peer median | Savings if 100% closed | Plausible range |
|---|---|---|---|
| A. Fewer hospital stays (Mosaic's cost: $12,671 per stay) | 1,238 stays | $15.7M | $8.3M to $24.0M |
| B. Fewer SNF stays ($13,499 per stay) | 343 stays | $4.6M | $0.6M to $6.2M |
| C. Lower outpatient facility spending (ER, imaging, hospital outpatient) | $26.4M | $26.4M | $7.4M to $44.3M |

| Scenario | Gross Medicare savings | Share of Mosaic's spending | Mosaic's share at 75% |
|---|---|---|---|
| Close 25% of the gap | $11.7M | 1.9% | $8.8M |
| Close 50% of the gap | $23.4M | 3.9% | $17.5M |
| Close 100% of the gap | $46.8M | 7.7% | $35.1M |

Pathways A and B are the more precise estimate. Pathway C has the widest range because outpatient facility spending also includes surgery and clinic visits.

**The admissions gap comes from the ER.** Mosaic has about 1,927 more ER visits ending in a hospital stay than its peer median would predict, which is more than its 1,238 excess hospital stays overall. Its admissions that do not start in the ER appear to be at or below the peer level. (The two figures come from slightly different CMS measures, so this is a direction, not an exact count.)

---

## Recommendations

1. **Focus prevention on the ER front door.** Use internal claims and Epic data to find the patients and conditions behind ER visits that end in admission. Typical levers include same-day primary care access, follow-up after an ER visit, and care management for patients with repeat ER use. Reducing admissions alone, without preventing the ER visit, may move cost into outpatient observation instead of removing it.
2. **Track the ER-to-admission rate against the peer median every quarter.** At 212.6 per 1,000 vs. 171.9, it is Mosaic's largest gap and the one that drives pathways A and B. Keep reporting the four strengths above alongside it, so improvement in one area does not hide a slip in another.

---

## How the analysis was done

Four years of CMS results (about 470 ACOs per year) were loaded into MySQL and checked against Henry Ford's public figures. File values matched: $27.17M vs. $27.2M announced for PY2024 (4.51% vs. 4.5%), and $34.08M vs. $34.1M for PY2025. Mosaic was compared with the 25 two-sided ACOs most similar to it in size, patient risk score, share of dual-eligible patients and share of patients aged 75+. Spending and per-patient use were divided by each ACO's risk score, and a gap was called an opportunity only when Mosaic fell outside the 95% confidence interval for the peer median.

## Limitations

- **Public, ACO-level data only.** It shows that Mosaic has more ER-originated stays, but not which patients or conditions drive them.
- **Original Medicare only.** The Shared Savings Program does not cover Medicare Advantage members, including Health Alliance Plan members, who are Henry Ford's fastest-growing Medicare population.
- **Remaining differences from peers.** Mosaic's patients are somewhat sicker and younger than its peers' (standardized differences of +0.34 and -0.44). Risk scores include age, sex and diagnoses, but not social needs. Mosaic also has a higher share of dual-eligible patients than its peers' median.
- **Risk adjustment of visit rates is approximate.** CMS risk scores are built to predict cost, not visit counts.
- **Network changes.** Mosaic's dual-eligible share fell from 14.4% (PY2022) to 9.6% (PY2025), which likely reflects changes in its network, so year-to-year trends are not fully comparable.
- **Savings are gross Medicare estimates.** Mosaic's share assumes an unchanged benchmark. CMS updates benchmarks over time.
- **Associations, not causes.** The analysis shows where Mosaic differs from similar ACOs, not why.

---

*Data: CMS Medicare Shared Savings Program Performance Year Financial and Quality Results (data.cms.gov). Public figures: Henry Ford Health news releases on Mosaic ACO shared savings, December 2025 and December 2026. Full code, decision log and dashboard: https://github.com/Rutvikmerai/mosaic-aco-savings-analysis.*
