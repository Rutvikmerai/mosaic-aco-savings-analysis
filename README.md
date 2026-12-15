# Mosaic ACO: Where the Next Round of Medicare Savings Could Come From

An analysis of public CMS Medicare Shared Savings Program data for Mosaic ACO, Henry Ford Health's accountable care organization (ACO), comparing it with the 25 most similar ACOs in the country. Built with MySQL, Excel and Power BI.

*Independent portfolio project using only public data. Not affiliated with or reviewed by Henry Ford Health. All dollar figures are estimates.*

![Mosaic at a glance](images/dashboard_page1_overview.jpg)

---

## Findings

1. **Mosaic's total cost is already below its peers.** After adjusting for patient risk, Mosaic spends $12,799 per patient vs. a peer median of $13,082 (2.2% lower). Its savings grew from $14.3M (2.69% savings rate) in PY2022 to $34.1M (5.33%) in PY2025.
2. **The gap is acute care that starts in the ER.** Six measures are outside the 95% confidence interval for the peer median: ER visits ending in a hospital stay (+23.7%), SNF stays (+18.8%), outpatient facility spending (+14.6%), ER visits (+11.2%), hospital stays (+10.4%) and CT scans (+8.5%).
3. **Care costs less once patients are in it.** Physician/Part B spending is 14.5% below peers, SNF stays are shorter (23 vs. 25 days) and 8.8% cheaper, and inpatient spending is only 1.4% higher despite 10.4% more hospital stays.
4. **Closing 25% to 50% of the gap would save Medicare an estimated $11.7M to $23.4M a year** (1.9% to 3.9% of Mosaic's $605M in spending), or about $8.8M to $17.5M for Mosaic at its 75% sharing rate.

**Recommendation:** focus prevention on ER visits that end in admission, Mosaic's largest gap (212.6 vs. 171.9 per 1,000), and track that rate against the peer median every quarter. Full memo: [`docs/2026-12-14_mosaic-aco-savings-recommendations.md`](docs/2026-12-14_mosaic-aco-savings-recommendations.md)

![Where the next savings are](images/dashboard_page2_savings.jpg)

---

## The business question

Mosaic ACO earned Medicare shared savings every year from PY2022 to PY2025. A population health team with limited staff needs to know where the next savings are most likely to come from: which kinds of care, compared with which peers, and how much they are worth. Comparing Mosaic with every ACO would be unfair, because ACOs differ in size, patient risk and income mix, so this project builds a matched peer group first.

**Audience:** health system population health and value-based care analytics teams.

---

## Approach

| Step | Tool | What was done |
|---|---|---|
| 1. Load | MySQL | Loaded four years of CMS results (PY2022 to PY2025, 164 to 200 columns per year) into staging tables, all as text, so nothing was lost or changed on import |
| 2. Clean | MySQL | Built one panel table (one row per ACO per year, about 470 ACOs a year) with 61 columns chosen from the business questions. Suppressed values became NULL instead of 0 |
| 3. Validate | MySQL | Matched Henry Ford's public figures: $27.17M vs. $27.2M announced (PY2024, 4.51% vs. 4.5%) and $34.08M vs. $34.1M (PY2025). Found that CMS switched five columns from percents to fractions in PY2025 and corrected them |
| 4. Risk-adjust | MySQL | Combined CMS's four HCC risk scores into one score per ACO, weighted by person-years, and divided spending and per-patient use by it |
| 5. Match peers | MySQL | Picked the 25 two-sided ACOs closest to Mosaic on size, risk score, dual-eligible share and share aged 75+ (standardized distance). Checked balance with standardized differences and tested a second weighting: 22 of 25 peers stayed the same |
| 6. Find gaps | MySQL | Compared Mosaic with the peer median on 21 measures. Flagged an opportunity only when Mosaic fell outside the 95% confidence interval for the median |
| 7. Estimate savings | MySQL | Three pathways that cover separate pools of Medicare dollars (inpatient, skilled nursing, outpatient facility), so nothing is counted twice. Used Mosaic's own lower cost per stay |
| 8. Present | Power BI, Excel | Two-page dashboard with a measure selector and a savings scenario slider; one-page memo |

---

## Data

| Dataset | Source | Years |
|---|---|---|
| Shared Savings Program Performance Year Financial and Quality Results | [data.cms.gov](https://data.cms.gov/medicare-shared-savings-program/performance-year-financial-and-quality-results) | PY2022 to PY2025 |
| Data dictionaries for each year | data.cms.gov | PY2022 to PY2025 |

Mosaic is identified by ACO ID **A5033**. Its name in the file changed from "Mosaic ACO" (PY2022 to PY2023) to "Henry Ford Physicians Accountable Care Organization, LLC" (PY2024 to PY2025), so all filters use the ID. PY2021 was left out because A5033 does not appear in that year's file. See [`docs/data_sources.md`](docs/data_sources.md).

---

## Repository structure

```
mosaic-aco-savings-analysis/
├── data/
│   ├── raw/          CMS files as downloaded (never edited)
│   └── clean/        Tables exported for Power BI (dash_*.csv)
├── sql/              Scripts, run in number order (old versions in sql/old/)
├── excel/            Column map across years
├── dashboard/        Power BI file (.pbix) and PDF export
├── docs/             Decision log, data sources, recommendation memo
└── images/           Dashboard screenshots
```

---

## How to reproduce

Requirements: MySQL 8.0 or newer (window functions), MySQL Workbench, Power BI Desktop.

1. Turn on local file loading: run `SET GLOBAL local_infile = 1;` and add `OPT_LOCAL_INFILE=1` under Edit Connection > Advanced > Others in Workbench.
2. Download the four yearly CSV files into `data/raw/` as `py2022_aco_results.csv` to `py2025_aco_results.csv`.
3. In `sql/01_load_staging_v3.sql`, set the file path to your `data/raw/` folder.
4. Run the scripts in order:

| Script | Purpose |
|---|---|
| `01_load_staging_v3.sql` | Load raw files into staging tables |
| `02_build_aco_panel_v2.sql` | Build the clean panel table and fix the PY2025 unit change |
| `03_validate.sql` | Check Mosaic against public figures, savings math and blanks |
| `04_risk_and_peers.sql` | Weighted risk score, risk-adjusted spending, 25 matched peers |
| `05_matching_check.sql` | Second peer weighting and balance check (sensitivity test) |
| `06_gap_analysis.sql` | Mosaic vs. peers on 21 measures, with confidence intervals |
| `07_savings_scenarios.sql` | Savings by pathway and scenario |
| `08_dashboard_tables.sql` | Clean tables for Power BI |

5. Export the six `dash_` tables to `data/clean/` as CSV and open `dashboard/mosaic_aco_dashboard.pbix`.

---

## Decisions

Every judgment call is recorded in [`docs/decision_log.md`](docs/decision_log.md) (D1 to D16). A few that change the results:

- **D2:** analysis starts in PY2022, the first year A5033 appears.
- **D7:** PY2025 savings rate, sharing rate, quality score, dual-eligible share and long-term institutional share were stored as fractions instead of percents. Without the fix, PY2025 savings would look close to zero.
- **D11 to D12:** peers matched on size, risk, dual-eligible share and age, not on spending or use, because those are the outcomes being compared.
- **D15:** savings estimated by pathway, with ER-originated stays reported as context only, since they are already counted in the hospital-stay pathway.

---

## Limitations

- Public data is ACO-level only. It shows that Mosaic has more ER-originated stays, but not which patients or conditions drive them.
- The Shared Savings Program covers Original Medicare only, not Medicare Advantage members such as Health Alliance Plan's.
- Mosaic's patients are somewhat sicker and younger than its peers' (standardized differences of +0.34 and -0.44), and it has a higher dual-eligible share than the peer median. Risk scores include age, sex and diagnoses but not social needs.
- Dividing visit rates by a cost-based risk score is an approximation.
- The confidence interval method treats the 25 peers like a sample, although they were chosen by similarity.
- Mosaic's dual-eligible share fell from 14.4% to 9.6% between PY2022 and PY2025, which likely reflects network changes, so trends are not fully comparable.
- Savings are gross Medicare estimates. Mosaic's share assumes an unchanged benchmark.
- Results show associations, not causes.

---

## With patient-level data, the next steps would be

1. Break ER-originated admissions down by condition, time of day and patient to find the main drivers.
2. Build a risk model for repeat ER use and test whether care management outreach lowers it.
3. Check whether lower admissions shift cost into outpatient observation stays.

---

## Author

**Rutvik Merai**, MS in Information Systems, Cleveland State University
[LinkedIn](https://linkedin.com/in/rutvikmerai) · [Portfolio](https://rutvikmerai.github.io) · merairutvik@gmail.com

Related project: [Kettering Health readmission penalty analysis](https://github.com/Rutvikmerai/kettering-readmission-penalty-analysis)
