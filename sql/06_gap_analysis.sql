-- 06_gap_analysis.sql
-- Phase 4: compare Mosaic with its 25 matched peers (Version A) on spending,
-- utilization and quality; find opportunity areas and strengths.
-- Creates tables for Power BI: measure_dict, gap_2025, gap_trend. Safe to run again.
USE mosaic_aco;

-- ============================================================
-- PART 1. Measure list: name, label, category, which direction is "better",
-- and whether we risk-adjust it.
--   lower   = lower is better (spending, hospital use)
--   higher  = higher is better (quality score)
--   context = no clear "better" direction (hospice, primary care and specialist
--             visits): reported, never flagged as a problem or strength
-- risk_adjusted = 1: value divided by the ACO's weighted risk score
-- (CMS-HCC scores include age, sex and diagnoses), so sicker or older
-- populations are compared fairly.
-- ============================================================
DROP TABLE IF EXISTS measure_dict;
CREATE TABLE measure_dict (
  measure        VARCHAR(40) PRIMARY KEY,
  label          VARCHAR(80),
  category       VARCHAR(20),
  direction      VARCHAR(10),
  risk_adjusted  TINYINT,
  source_column  VARCHAR(40),
  sort_order     INT
);
INSERT INTO measure_dict VALUES
('total_spend','Total spending per patient ($)','Spending','lower',1,'Per_Capita_Exp_TOTAL_PY',1),
('inpatient_spend','Inpatient spending per patient ($)','Spending','lower',1,'CapAnn_INP_All',2),
('snf_spend','Skilled nursing (SNF) spending per patient ($)','Spending','lower',1,'CapAnn_SNF',3),
('outpatient_spend','Outpatient facility spending per patient ($)','Spending','lower',1,'CapAnn_OPD',4),
('physician_spend','Physician / Part B spending per patient ($)','Spending','lower',1,'CapAnn_PB',5),
('home_health_spend','Home health spending per patient ($)','Spending','lower',1,'CapAnn_HHA',6),
('dme_spend','Medical equipment (DME) spending per patient ($)','Spending','lower',1,'CapAnn_DME',7),
('ambulance_spend','Ambulance spending per patient ($)','Spending','lower',1,'CapAnn_AmbPay',8),
('hospice_spend','Hospice spending per patient ($)','Spending','context',1,'CapAnn_HSP',9),
('admissions','Hospital discharges per 1,000','Utilization','lower',1,'ADM',10),
('er_visits','ER visits per 1,000','Utilization','lower',1,'P_EDV_Vis',11),
('er_to_admit','ER visits leading to admission per 1,000','Utilization','lower',1,'P_EDV_Vis_HOSP',12),
('ct_scans','CT scans per 1,000','Utilization','lower',1,'P_CT_VIS',13),
('mri_scans','MRIs per 1,000','Utilization','lower',1,'P_MRI_VIS',14),
('snf_discharges','SNF discharges per 1,000','Utilization','lower',1,'P_SNF_ADM',15),
('snf_los','SNF average length of stay (days)','Utilization','lower',0,'SNF_LOS',16),
('snf_pay_per_stay','SNF payment per stay ($)','Utilization','lower',0,'SNF_PayperStay',17),
('pcp_visits','Primary care visits per 1,000','Utilization','context',1,'P_EM_PCP_Vis',18),
('specialist_visits','Specialist visits per 1,000','Utilization','context',1,'P_EM_SP_Vis',19),
('readmission_rate','30-day readmission rate (%)','Quality','lower',0,'Measure_479 * 100',20),
('quality_score','Quality score (0-100)','Quality','higher',0,'QualScore',21);

-- ============================================================
-- PART 2. Long format: one row per ACO, year and measure
-- raw_val = value as reported; adj_val = risk-adjusted value (or raw if not adjusted)
-- ============================================================
DROP VIEW IF EXISTS v_measures_long;
CREATE VIEW v_measures_long AS
SELECT perf_year, ACO_ID, 'total_spend' AS measure, (Per_Capita_Exp_TOTAL_PY) AS raw_val, (Per_Capita_Exp_TOTAL_PY) / NULLIF(risk_wtd, 0) AS adj_val FROM v_aco_metrics_adj
UNION ALL
SELECT perf_year, ACO_ID, 'inpatient_spend' AS measure, (CapAnn_INP_All) AS raw_val, (CapAnn_INP_All) / NULLIF(risk_wtd, 0) AS adj_val FROM v_aco_metrics_adj
UNION ALL
SELECT perf_year, ACO_ID, 'snf_spend' AS measure, (CapAnn_SNF) AS raw_val, (CapAnn_SNF) / NULLIF(risk_wtd, 0) AS adj_val FROM v_aco_metrics_adj
UNION ALL
SELECT perf_year, ACO_ID, 'outpatient_spend' AS measure, (CapAnn_OPD) AS raw_val, (CapAnn_OPD) / NULLIF(risk_wtd, 0) AS adj_val FROM v_aco_metrics_adj
UNION ALL
SELECT perf_year, ACO_ID, 'physician_spend' AS measure, (CapAnn_PB) AS raw_val, (CapAnn_PB) / NULLIF(risk_wtd, 0) AS adj_val FROM v_aco_metrics_adj
UNION ALL
SELECT perf_year, ACO_ID, 'home_health_spend' AS measure, (CapAnn_HHA) AS raw_val, (CapAnn_HHA) / NULLIF(risk_wtd, 0) AS adj_val FROM v_aco_metrics_adj
UNION ALL
SELECT perf_year, ACO_ID, 'dme_spend' AS measure, (CapAnn_DME) AS raw_val, (CapAnn_DME) / NULLIF(risk_wtd, 0) AS adj_val FROM v_aco_metrics_adj
UNION ALL
SELECT perf_year, ACO_ID, 'ambulance_spend' AS measure, (CapAnn_AmbPay) AS raw_val, (CapAnn_AmbPay) / NULLIF(risk_wtd, 0) AS adj_val FROM v_aco_metrics_adj
UNION ALL
SELECT perf_year, ACO_ID, 'hospice_spend' AS measure, (CapAnn_HSP) AS raw_val, (CapAnn_HSP) / NULLIF(risk_wtd, 0) AS adj_val FROM v_aco_metrics_adj
UNION ALL
SELECT perf_year, ACO_ID, 'admissions' AS measure, (ADM) AS raw_val, (ADM) / NULLIF(risk_wtd, 0) AS adj_val FROM v_aco_metrics_adj
UNION ALL
SELECT perf_year, ACO_ID, 'er_visits' AS measure, (P_EDV_Vis) AS raw_val, (P_EDV_Vis) / NULLIF(risk_wtd, 0) AS adj_val FROM v_aco_metrics_adj
UNION ALL
SELECT perf_year, ACO_ID, 'er_to_admit' AS measure, (P_EDV_Vis_HOSP) AS raw_val, (P_EDV_Vis_HOSP) / NULLIF(risk_wtd, 0) AS adj_val FROM v_aco_metrics_adj
UNION ALL
SELECT perf_year, ACO_ID, 'ct_scans' AS measure, (P_CT_VIS) AS raw_val, (P_CT_VIS) / NULLIF(risk_wtd, 0) AS adj_val FROM v_aco_metrics_adj
UNION ALL
SELECT perf_year, ACO_ID, 'mri_scans' AS measure, (P_MRI_VIS) AS raw_val, (P_MRI_VIS) / NULLIF(risk_wtd, 0) AS adj_val FROM v_aco_metrics_adj
UNION ALL
SELECT perf_year, ACO_ID, 'snf_discharges' AS measure, (P_SNF_ADM) AS raw_val, (P_SNF_ADM) / NULLIF(risk_wtd, 0) AS adj_val FROM v_aco_metrics_adj
UNION ALL
SELECT perf_year, ACO_ID, 'snf_los' AS measure, (SNF_LOS) AS raw_val, (SNF_LOS) AS adj_val FROM v_aco_metrics_adj
UNION ALL
SELECT perf_year, ACO_ID, 'snf_pay_per_stay' AS measure, (SNF_PayperStay) AS raw_val, (SNF_PayperStay) AS adj_val FROM v_aco_metrics_adj
UNION ALL
SELECT perf_year, ACO_ID, 'pcp_visits' AS measure, (P_EM_PCP_Vis) AS raw_val, (P_EM_PCP_Vis) / NULLIF(risk_wtd, 0) AS adj_val FROM v_aco_metrics_adj
UNION ALL
SELECT perf_year, ACO_ID, 'specialist_visits' AS measure, (P_EM_SP_Vis) AS raw_val, (P_EM_SP_Vis) / NULLIF(risk_wtd, 0) AS adj_val FROM v_aco_metrics_adj
UNION ALL
SELECT perf_year, ACO_ID, 'readmission_rate' AS measure, (Measure_479 * 100) AS raw_val, (Measure_479 * 100) AS adj_val FROM v_aco_metrics_adj
UNION ALL
SELECT perf_year, ACO_ID, 'quality_score' AS measure, (QualScore) AS raw_val, (QualScore) AS adj_val FROM v_aco_metrics_adj;

-- ============================================================
-- PART 3. Peer statistics for each measure (PY2025)
-- median, 95% confidence interval for the median (order-statistic method:
-- for 25 peers, the 8th and 18th sorted values), and quartiles.
-- ============================================================
DROP TABLE IF EXISTS peer_stats_2025;
CREATE TABLE peer_stats_2025 AS
SELECT measure,
       MAX(n) AS n_peers,
       AVG(CASE WHEN rn IN (FLOOR((n + 1) / 2), CEIL((n + 1) / 2)) THEN adj_val END) AS peer_median,
       MAX(CASE WHEN rn = GREATEST(1, ROUND(n / 2 - 0.98 * SQRT(n)))     THEN adj_val END) AS ci_low,
       MAX(CASE WHEN rn = LEAST(n, ROUND(n / 2 + 1 + 0.98 * SQRT(n)))    THEN adj_val END) AS ci_high,
       MAX(CASE WHEN rn = GREATEST(1, CEIL(0.25 * n)) THEN adj_val END) AS peer_p25,
       MAX(CASE WHEN rn = GREATEST(1, CEIL(0.75 * n)) THEN adj_val END) AS peer_p75
FROM (
  SELECT l.measure, l.adj_val,
         ROW_NUMBER() OVER (PARTITION BY l.measure ORDER BY l.adj_val) AS rn,
         COUNT(*)     OVER (PARTITION BY l.measure)                    AS n
  FROM v_measures_long l
  JOIN mosaic_peers p ON p.ACO_ID = l.ACO_ID
  WHERE l.perf_year = 2025 AND l.adj_val IS NOT NULL
) ranked
GROUP BY measure;

-- ============================================================
-- PART 4. Mosaic vs peers (PY2025), with a flag for each measure
-- Flags for "lower is better" (reversed for "higher is better"):
--   Opportunity     = Mosaic is above the upper end of the confidence interval
--   Above median    = worse than the peer median, but within the interval (could be noise)
--   Strength        = better than the best quarter of peers
--   In line         = everything else
-- ============================================================
DROP TABLE IF EXISTS gap_2025;
CREATE TABLE gap_2025 AS
SELECT d.sort_order, d.category, d.measure, d.label, d.direction, d.risk_adjusted,
       m.raw_val AS mosaic_raw,
       m.adj_val AS mosaic_value,
       s.peer_median, s.ci_low, s.ci_high, s.peer_p25, s.peer_p75, s.n_peers,
       m.adj_val - s.peer_median                               AS gap_vs_median,
       (m.adj_val - s.peer_median) / NULLIF(s.peer_median, 0) * 100 AS gap_pct,
       pr.pct_peers_below_mosaic,
       CASE
         WHEN d.direction = 'context' THEN 'Context only'
         WHEN d.direction = 'lower'  AND m.adj_val > s.ci_high     THEN 'Opportunity'
         WHEN d.direction = 'lower'  AND m.adj_val < s.peer_p25    THEN 'Strength'
         WHEN d.direction = 'lower'  AND m.adj_val > s.peer_median THEN 'Above median (not significant)'
         WHEN d.direction = 'higher' AND m.adj_val < s.ci_low      THEN 'Opportunity'
         WHEN d.direction = 'higher' AND m.adj_val > s.peer_p75    THEN 'Strength'
         WHEN d.direction = 'higher' AND m.adj_val < s.peer_median THEN 'Below median (not significant)'
         ELSE 'In line'
       END AS flag
FROM measure_dict d
JOIN v_measures_long m ON m.measure = d.measure AND m.perf_year = 2025 AND m.ACO_ID = 'A5033'
JOIN peer_stats_2025 s ON s.measure = d.measure
LEFT JOIN (
  SELECT l.measure,
         SUM(l.adj_val < mo.adj_val) * 100.0 / COUNT(*) AS pct_peers_below_mosaic
  FROM v_measures_long l
  JOIN mosaic_peers p ON p.ACO_ID = l.ACO_ID
  JOIN v_measures_long mo ON mo.measure = l.measure AND mo.perf_year = 2025 AND mo.ACO_ID = 'A5033'
  WHERE l.perf_year = 2025 AND l.adj_val IS NOT NULL
  GROUP BY l.measure
) pr ON pr.measure = d.measure;

-- ============================================================
-- PART 5. Trend: Mosaic vs peer median, PY2022-PY2025 (same 25 peers every year)
-- ============================================================
DROP TABLE IF EXISTS gap_trend;
CREATE TABLE gap_trend AS
SELECT t.perf_year, t.measure, d.label, d.category,
       mo.adj_val AS mosaic_value,
       t.peer_median, t.n_peers
FROM (
  SELECT perf_year, measure, MAX(n) AS n_peers,
         AVG(CASE WHEN rn IN (FLOOR((n + 1) / 2), CEIL((n + 1) / 2)) THEN adj_val END) AS peer_median
  FROM (
    SELECT l.perf_year, l.measure, l.adj_val,
           ROW_NUMBER() OVER (PARTITION BY l.perf_year, l.measure ORDER BY l.adj_val) AS rn,
           COUNT(*)     OVER (PARTITION BY l.perf_year, l.measure)                    AS n
    FROM v_measures_long l
    JOIN mosaic_peers p ON p.ACO_ID = l.ACO_ID
    WHERE l.adj_val IS NOT NULL
  ) r
  GROUP BY perf_year, measure
) t
JOIN measure_dict d ON d.measure = t.measure
LEFT JOIN v_measures_long mo ON mo.measure = t.measure AND mo.perf_year = t.perf_year AND mo.ACO_ID = 'A5033';

-- ============================================================
-- RESULTS
-- ============================================================
-- Result 1: the gap table, opportunities first
SELECT category, label, flag,
       ROUND(mosaic_value, 2)  AS mosaic,
       ROUND(peer_median, 2)   AS peer_median,
       CONCAT(ROUND(ci_low, 2), ' to ', ROUND(ci_high, 2)) AS ci_95,
       ROUND(gap_pct, 1)       AS gap_pct,
       ROUND(pct_peers_below_mosaic, 0) AS pct_peers_below_mosaic,
       risk_adjusted
FROM gap_2025
ORDER BY FIELD(flag, 'Opportunity', 'Above median (not significant)',
               'Below median (not significant)', 'In line', 'Strength', 'Context only'),
         gap_pct DESC;

-- Result 2: how many peers had data for each year (should be close to 25)
SELECT perf_year, MIN(n_peers) AS min_peers, MAX(n_peers) AS max_peers
FROM gap_trend
GROUP BY perf_year
ORDER BY perf_year;
