# Decision log

Every judgment call made during the analysis, in the order it was made. D = decision, F = finding.

### D1: Identify Mosaic by ACO_ID, not name

ACO A5033 appears as "Mosaic ACO" in PY2022–PY2023 and as "Henry Ford Physicians Accountable Care Organization, LLC" in PY2024–PY2025. Names change across years, so all joins and filters use ACO_ID = 'A5033'.

### D2: Analysis window starts in PY2022

Searched PY2021 by ID (A5033) and by "Ford", "HFACO", "Covenant", "Jackson Health". Only false matches found (Hartford HealthCare ACO, CT; Covenant ACO, Lubbock, TX). No predecessor identified, so PY2021 is excluded and all analysis (Mosaic and peers) uses PY2022–PY2025.

### D3: Kept 61 core columns present in every year

All 61 columns used in the analysis exist with identical names in PY2022–PY2025. Other columns (payment adjustments, detailed quality measures) vary by year and are not needed. See column_map_v2.xlsx.

### D4: Suppressed and blank values stored as NULL, not 0

Treating suppressed values as 0 would understate spending. NULLs are excluded from averages and medians automatically.

### D5: Staging tables use MyISAM

The PY2025 file has 200 columns, which exceeds InnoDB's row size limit (error 1118). Temporary staging tables use MyISAM; the final aco_panel table stays InnoDB.

### D6: Validation against public figures passed

Mosaic (A5033) GenSaveLoss = $27.17M (PY2024, 4.51%) and $34.08M (PY2025); EarnSaveLoss = $25.05M (PY2025). Matches Henry Ford announcements ($27.2M at 4.5%; $34.1M, $25.1M kept). Public "shared savings" figures refer to generated savings; Mosaic keeps 75% (FinalShareRate).

### D7: CMS changed units in PY2025

Sav_rate, FinalShareRate, QualScore, Perc_Dual and Perc_LTI are fractions in PY2025 but percents in PY2022–PY2024 (found by comparing yearly averages). Fix built into 02_build_aco_panel_v2.sql: PY2025 values x 100, and Sav_rate recalculated for all years as BnchmkMinExp / ABtotBnchmk x 100 (matched CMS exactly for PY2022–PY2024: 0 mismatches). Measure_479 is a fraction in all years and was left unchanged.

### D8: Readmission rate missing for some ACOs

Measure_479 is NULL for 14–29 ACOs per year. These ACOs are excluded from readmission comparisons only, not from the rest of the analysis.

### D9: Column selection: 61 of up to 200 columns

Kept columns that (1) answer a project question (savings, peer matching, spending/utilization gaps, scenarios), (2) exist in all of PY2022–PY2025, (3) describe results rather than payment mechanics, (4) are not duplicates. Excluded benchmark-year history (_BY1–_BY3), payment adjustments, year-specific quality measure detail, technical risk inputs, small subcategories, and CAHPS/race counts (possible add-ons). All columns remain in the staging tables and can be added in script 02.

### D10: Weighted risk score

Combined the four CMS HCC risk scores (ESRD, disabled, aged dual, aged non-dual) into one score per ACO-year, weighted by person-years. Risk-adjusted spending = total spending per patient / weighted risk score.

### D11: Matched peer group (PY2025)

Selected the 25 ACOs closest to Mosaic on log patient count, weighted risk score, % dual eligible and % aged 75+ (standardized z-scores, Euclidean distance), with an exact match on risk model (two-sided). Spending and utilization were deliberately NOT used for matching, because they are the outcomes being compared.

### D12: Peer matching: tested two versions, chose Version A

Version A: all four matching variables weighted equally. Version B: risk score and % dual eligible weighted double. Standardized differences (SMD) vs. peer average: Size 0.10 (A) / 0.17 (B); Risk 0.34 / 0.27; Dual 0.21 / 0.22; Age 75+ -0.44 / -0.46 (unmatched baseline: 1.15, 0.43, -0.04, -0.79). 22 of 25 peers are the same in both versions, so the peer group is stable. Chose Version A: nearly identical balance, simpler to explain. Remaining imbalance: Mosaic patients are somewhat sicker and younger. Handled by comparing risk-adjusted spending (CMS-HCC scores include age, sex and diagnoses) and noted in memo limitations.

### D13: Gap analysis method

21 measures compared with the 25 matched peers (PY2025). Spending and per-patient utilization divided by the weighted risk score; readmission rate (already risk-standardized by CMS), quality score and per-stay SNF measures left unadjusted. Hospice, primary care and specialist visits treated as context (no clear better direction). Flags: "Opportunity" only when Mosaic is outside the 95% confidence interval for the peer median (order-statistic method, 8th–18th of 25); "Strength" when better than the best peer quartile.

### D14: Peer counts in trend years

The 25 peers were chosen on PY2025. Data available for 20 (PY2022), 21 (PY2023), 23 (PY2024) and 25 (PY2025) peers, because some joined the program later. Trend medians use the peers available each year.

### F1: Mosaic's total cost is in line with peers; the gap is in

acute-care use. Risk-adjusted total spending: $12,799 vs. peer median $13,082 (-2.2%, not significant). Significant opportunities: ER visits leading to admission (+23.7%), SNF stays (+18.8%), outpatient facility spending (+14.6%), ER visits (+11.2%), hospital discharges (+10.4%), CT scans (+8.5%). Strengths: physician/Part B spending (-14.5%), SNF payment per stay (-8.8%), SNF length of stay (-8.0%), MRIs (-6.8%).

### D15: Savings method: three non-overlapping pathways

A: excess hospital stays x Mosaic's cost per stay (inpatient dollars). B: excess SNF stays x Mosaic's payment per SNF stay (SNF dollars). C: outpatient facility spending gap (outpatient dollars). ER-to-admission gap reported as context only (already inside A). Gaps converted from risk-adjusted to Mosaic's scale (peer value x Mosaic risk score) and multiplied by person-years. Mosaic's own (lower) cost per stay used: conservative. Ranges from the 95% CI of the peer median. Results are estimated gross Medicare savings; Mosaic's share shown at its 75% sharing rate assuming an unchanged benchmark.

### F2: Estimated savings

Pathway A (hospital stays): 1,238 excess stays x $12,671 = $15.7M (range $8.3M–$24.0M). Pathway B (SNF): 343 excess stays x $13,499 = $4.6M ($0.6M–$6.2M). Pathway C (outpatient facility): $26.4M ($7.4M–$44.3M). Total if 25%–50% of gap closed: $11.7M–$23.4M gross Medicare savings (1.9%–3.9% of $605M); ~$8.8M–$17.5M Mosaic share at 75%. Cross-checks: inpatient spending gap only $2.3M and total spending $13.4M BELOW peers, because lower cost per stay offsets volume. ER-originated admissions exceed peers by 1,927, more than the total excess stays (1,238): the admissions gap is concentrated in the ER.

### D16: Dashboard design

2 pages in Power BI from CSV exports (data\clean\). Page 1: Mosaic's results, trend, validation against public figures, risk-adjusted spending vs. peers. Page 2: gap table (21 measures), Mosaic vs. each peer for a selected measure with peer median line, savings scenario slider (default 25%, the conservative headline), savings by pathway, strengths and caveats. Colors: Mosaic dark blue, peers gray, opportunity orange, strength green.
