-- 07_savings_scenarios.sql
-- Phase 5: turn Mosaic's gaps into estimated gross Medicare savings (PY2025).
-- Uses the peer statistics from 06_gap_analysis.sql. Safe to run again.
-- All results are ESTIMATES of gross Medicare savings, not Henry Ford revenue.
USE mosaic_aco;

-- ============================================================
-- PART 1. Mosaic's inputs (PY2025, actual reported values)
-- person_years: CMS rates are "per 1,000 person-years" and spending is
-- "per person-year", so we multiply by person-years, not patient count.
-- cost_per_admission: Mosaic's inpatient spending / its admission rate
-- (we keep Mosaic's own, lower-than-peers cost per stay: a conservative choice).
-- ============================================================
DROP TABLE IF EXISTS savings_inputs;
CREATE TABLE savings_inputs AS
SELECT N_AB,
       N_AB_Year_PY                       AS person_years,
       risk_wtd,
       ABtotExp                           AS total_medicare_spending,
       Per_Capita_Exp_TOTAL_PY,
       FinalShareRate,
       ADM, CapAnn_INP_All,
       CapAnn_INP_All / NULLIF(ADM / 1000, 0) AS cost_per_admission,
       P_SNF_ADM, SNF_PayperStay, CapAnn_SNF,
       CapAnn_OPD, P_EDV_Vis, P_EDV_Vis_HOSP
FROM v_aco_metrics
WHERE perf_year = 2025 AND ACO_ID = 'A5033';

-- ============================================================
-- PART 2. Three separate savings pathways (no double counting)
-- Each pathway covers a DIFFERENT pot of Medicare dollars:
--   A. Inpatient dollars : fewer hospital stays x Mosaic's cost per stay
--   B. SNF dollars       : fewer skilled nursing stays x Mosaic's payment per stay
--   C. Outpatient dollars: outpatient facility spending gap (ER, imaging, hospital outpatient)
-- The ER-to-admission gap is NOT added: those stays are already inside pathway A.
--
-- Gap = Mosaic's actual rate minus the peer target, converted from risk-adjusted
-- back to Mosaic's own scale (peer value x Mosaic's risk score).
--   events_gap         : gap to the peer MEDIAN (main estimate)
--   events_gap_low     : gap to the TOP of the 95% CI (smallest plausible gap)
--   events_gap_high    : gap to the BOTTOM of the 95% CI (largest plausible gap)
--   events_gap_stretch : gap to the best quarter of peers (25th percentile)
-- ============================================================
DROP TABLE IF EXISTS savings_pathways;
CREATE TABLE savings_pathways AS
SELECT 'A' AS pathway_id, 'Fewer hospital stays (inpatient)' AS pathway, 'hospital stays' AS unit,
       (i.ADM - s.peer_median * i.risk_wtd) / 1000 * i.person_years AS events_gap,
       (i.ADM - s.ci_high     * i.risk_wtd) / 1000 * i.person_years AS events_gap_low,
       (i.ADM - s.ci_low      * i.risk_wtd) / 1000 * i.person_years AS events_gap_high,
       (i.ADM - s.peer_p25    * i.risk_wtd) / 1000 * i.person_years AS events_gap_stretch,
       i.cost_per_admission AS cost_per_event
FROM savings_inputs i JOIN peer_stats_2025 s ON s.measure = 'admissions'
UNION ALL
SELECT 'B', 'Fewer skilled nursing (SNF) stays', 'SNF stays',
       (i.P_SNF_ADM - s.peer_median * i.risk_wtd) / 1000 * i.person_years,
       (i.P_SNF_ADM - s.ci_high     * i.risk_wtd) / 1000 * i.person_years,
       (i.P_SNF_ADM - s.ci_low      * i.risk_wtd) / 1000 * i.person_years,
       (i.P_SNF_ADM - s.peer_p25    * i.risk_wtd) / 1000 * i.person_years,
       i.SNF_PayperStay
FROM savings_inputs i JOIN peer_stats_2025 s ON s.measure = 'snf_discharges'
UNION ALL
SELECT 'C', 'Lower outpatient facility spending (ER, imaging, hospital outpatient)', 'dollars',
       (i.CapAnn_OPD - s.peer_median * i.risk_wtd) * i.person_years,
       (i.CapAnn_OPD - s.ci_high     * i.risk_wtd) * i.person_years,
       (i.CapAnn_OPD - s.ci_low      * i.risk_wtd) * i.person_years,
       (i.CapAnn_OPD - s.peer_p25    * i.risk_wtd) * i.person_years,
       1
FROM savings_inputs i JOIN peer_stats_2025 s ON s.measure = 'outpatient_spend';

-- ============================================================
-- PART 3. Scenarios: close 25%, 50% or 100% of the gap to the peer median,
-- or reach the best quarter of peers ("stretch"). Long format for Power BI.
-- mosaic_share_est: Mosaic's approximate share at its 2025 sharing rate (75%),
-- IF the benchmark stayed the same (in reality CMS updates benchmarks).
-- ============================================================
DROP TABLE IF EXISTS savings_scenarios;
CREATE TABLE savings_scenarios AS
SELECT p.pathway_id, p.pathway, sc.scenario, sc.sort_order,
       GREATEST(CASE sc.scenario
                  WHEN 'Close 25% of gap'  THEN 0.25 * p.events_gap
                  WHEN 'Close 50% of gap'  THEN 0.50 * p.events_gap
                  WHEN 'Close 100% of gap' THEN 1.00 * p.events_gap
                  WHEN 'Stretch: best quarter of peers' THEN p.events_gap_stretch
                END, 0) * p.cost_per_event AS gross_savings,
       GREATEST(CASE sc.scenario
                  WHEN 'Close 25% of gap'  THEN 0.25 * p.events_gap
                  WHEN 'Close 50% of gap'  THEN 0.50 * p.events_gap
                  WHEN 'Close 100% of gap' THEN 1.00 * p.events_gap
                  WHEN 'Stretch: best quarter of peers' THEN p.events_gap_stretch
                END, 0) * p.cost_per_event * i.FinalShareRate / 100 AS mosaic_share_est
FROM savings_pathways p
CROSS JOIN savings_inputs i
CROSS JOIN (
  SELECT 'Close 25% of gap' AS scenario, 1 AS sort_order
  UNION ALL SELECT 'Close 50% of gap', 2
  UNION ALL SELECT 'Close 100% of gap', 3
  UNION ALL SELECT 'Stretch: best quarter of peers', 4
) sc;

-- ============================================================
-- RESULTS
-- ============================================================
-- Result 1: Mosaic's inputs
SELECT N_AB, ROUND(person_years) AS person_years, ROUND(risk_wtd, 3) AS risk_wtd,
       ROUND(total_medicare_spending) AS total_medicare_spending,
       ROUND(cost_per_admission) AS cost_per_admission,
       ROUND(SNF_PayperStay) AS snf_pay_per_stay, FinalShareRate
FROM savings_inputs;

-- Result 2: gap size per pathway, with the plausible range
SELECT pathway_id, pathway, unit,
       ROUND(events_gap)         AS gap_vs_peer_median,
       CONCAT(ROUND(events_gap_low), ' to ', ROUND(events_gap_high)) AS plausible_range,
       ROUND(events_gap_stretch) AS gap_vs_best_quarter,
       ROUND(cost_per_event)     AS cost_per_event,
       ROUND(GREATEST(events_gap, 0) * cost_per_event) AS savings_full_gap,
       CONCAT('$', FORMAT(GREATEST(events_gap_low, 0) * cost_per_event, 0), ' to $',
              FORMAT(GREATEST(events_gap_high, 0) * cost_per_event, 0)) AS savings_range
FROM savings_pathways
ORDER BY pathway_id;

-- Result 3: scenario totals (all three pathways added together)
SELECT scenario,
       CONCAT('$', FORMAT(SUM(gross_savings), 0))    AS gross_medicare_savings,
       CONCAT('$', FORMAT(SUM(mosaic_share_est), 0)) AS mosaic_share_at_75pct,
       ROUND(SUM(gross_savings) / MAX(i.total_medicare_spending) * 100, 2) AS pct_of_total_spending
FROM savings_scenarios
CROSS JOIN savings_inputs i
GROUP BY scenario, sort_order
ORDER BY sort_order;

-- Result 4: cross-checks and context (NOT added to totals)
--   a) How many of pathway A's extra stays start in the ER?
--   b) Spending-gap view: if Mosaic matched peer SPENDING (not rates), what is the gap?
--      If (b) is much smaller than A or B, Mosaic's lower cost per stay is already
--      offsetting its higher volume. Say so in the memo.
SELECT 'ER visits leading to admission: extra events vs peer median' AS check_item,
       ROUND((i.P_EDV_Vis_HOSP - s.peer_median * i.risk_wtd) / 1000 * i.person_years) AS value
FROM savings_inputs i JOIN peer_stats_2025 s ON s.measure = 'er_to_admit'
UNION ALL
SELECT 'Inpatient SPENDING gap vs peer median ($)',
       ROUND((i.CapAnn_INP_All - s.peer_median * i.risk_wtd) * i.person_years)
FROM savings_inputs i JOIN peer_stats_2025 s ON s.measure = 'inpatient_spend'
UNION ALL
SELECT 'SNF SPENDING gap vs peer median ($)',
       ROUND((i.CapAnn_SNF - s.peer_median * i.risk_wtd) * i.person_years)
FROM savings_inputs i JOIN peer_stats_2025 s ON s.measure = 'snf_spend'
UNION ALL
SELECT 'TOTAL SPENDING gap vs peer median ($)',
       ROUND((i.Per_Capita_Exp_TOTAL_PY - s.peer_median * i.risk_wtd) * i.person_years)
FROM savings_inputs i JOIN peer_stats_2025 s ON s.measure = 'total_spend';
