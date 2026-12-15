-- 04_risk_and_peers.sql
-- Phase 3: weighted risk score, risk-adjusted spending, matched peer group.
-- Safe to run again: it drops and recreates its views and tables.
USE mosaic_aco;

-- ============================================================
-- PART 1. Add calculated measures for every ACO and year
-- ============================================================
-- risk_wtd   : one HCC risk score per ACO, averaging the four patient groups
--              (ESRD, disabled, aged dual, aged non-dual) weighted by person-years.
--              1.0 = average Medicare patient; 1.10 = 10% sicker than average.
-- pct_75plus : share of patients aged 75 or older.
-- log_size   : natural log of patient count, so a 10,000 vs 20,000 gap counts
--              about as much as 50,000 vs 100,000.
-- risk_group : One-Sided or Two-Sided risk model (used for exact matching).
DROP VIEW IF EXISTS v_aco_metrics;
CREATE VIEW v_aco_metrics AS
SELECT
  p.*,
  ( COALESCE(CMS_HCC_RiskScore_ESRD_PY * N_AB_Year_ESRD_PY, 0)
  + COALESCE(CMS_HCC_RiskScore_DIS_PY  * N_AB_Year_DIS_PY, 0)
  + COALESCE(CMS_HCC_RiskScore_AGDU_PY * N_AB_Year_AGED_Dual_PY, 0)
  + COALESCE(CMS_HCC_RiskScore_AGND_PY * N_AB_Year_AGED_NonDual_PY, 0) )
  / NULLIF( COALESCE(N_AB_Year_ESRD_PY, 0) + COALESCE(N_AB_Year_DIS_PY, 0)
          + COALESCE(N_AB_Year_AGED_Dual_PY, 0) + COALESCE(N_AB_Year_AGED_NonDual_PY, 0), 0)
    AS risk_wtd,
  (N_Ben_Age_75_84 + N_Ben_Age_85plus) * 100.0
  / NULLIF(N_Ben_Age_0_64 + N_Ben_Age_65_74 + N_Ben_Age_75_84 + N_Ben_Age_85plus, 0)
    AS pct_75plus,
  LN(N_AB) AS log_size,
  CASE WHEN Risk_Model LIKE 'Two%' THEN 'Two-Sided'
       WHEN Risk_Model LIKE 'One%' THEN 'One-Sided'
       ELSE Risk_Model END AS risk_group
FROM aco_panel p;

-- Risk-adjusted spending: spending per patient divided by risk score.
-- Lets us compare an ACO with sicker patients fairly against one with healthier patients.
DROP VIEW IF EXISTS v_aco_metrics_adj;
CREATE VIEW v_aco_metrics_adj AS
SELECT m.*, Per_Capita_Exp_TOTAL_PY / NULLIF(risk_wtd, 0) AS risk_adj_spend
FROM v_aco_metrics m;

-- Check: Mosaic's new measures by year
SELECT perf_year, N_AB, ROUND(risk_wtd, 3) AS risk_wtd,
       ROUND(Per_Capita_Exp_TOTAL_PY, 0) AS spend_per_patient,
       ROUND(risk_adj_spend, 0) AS risk_adj_spend,
       ROUND(pct_75plus, 1) AS pct_75plus, ROUND(Perc_Dual, 1) AS perc_dual, risk_group
FROM v_aco_metrics_adj
WHERE ACO_ID = 'A5033'
ORDER BY perf_year;

-- ============================================================
-- PART 2. Find the 25 ACOs most like Mosaic (PY2025)
-- ============================================================
-- Step 2a: standardize each matching variable (z-score = how many standard
-- deviations above or below the average ACO). This puts size, risk, dual share
-- and age on the same scale so no single variable dominates the distance.
DROP VIEW IF EXISTS v_match_2025;
CREATE VIEW v_match_2025 AS
SELECT ACO_ID, ACO_Name, risk_group,
  (log_size   - AVG(log_size)   OVER()) / STDDEV_POP(log_size)   OVER() AS z_size,
  (risk_wtd   - AVG(risk_wtd)   OVER()) / STDDEV_POP(risk_wtd)   OVER() AS z_risk,
  (Perc_Dual  - AVG(Perc_Dual)  OVER()) / STDDEV_POP(Perc_Dual)  OVER() AS z_dual,
  (pct_75plus - AVG(pct_75plus) OVER()) / STDDEV_POP(pct_75plus) OVER() AS z_age
FROM v_aco_metrics
WHERE perf_year = 2025
  AND risk_wtd IS NOT NULL AND Perc_Dual IS NOT NULL
  AND pct_75plus IS NOT NULL AND N_AB > 0;

-- Step 2b: distance from Mosaic (straight-line distance across the four z-scores),
-- only among ACOs with the SAME risk model. Keep the closest 25.
-- We do NOT match on spending or utilization: those are what we compare next.
DROP TABLE IF EXISTS mosaic_peers;
CREATE TABLE mosaic_peers AS
SELECT z.ACO_ID, z.ACO_Name, z.risk_group,
       SQRT( POW(z.z_size - m.z_size, 2) + POW(z.z_risk - m.z_risk, 2)
           + POW(z.z_dual - m.z_dual, 2) + POW(z.z_age  - m.z_age,  2) ) AS distance
FROM v_match_2025 z
JOIN v_match_2025 m
  ON m.ACO_ID = 'A5033'
 AND z.risk_group = m.risk_group
WHERE z.ACO_ID <> 'A5033'
ORDER BY distance
LIMIT 25;

-- The peer list, closest first
SELECT ROW_NUMBER() OVER (ORDER BY distance) AS peer_rank,
       ACO_ID, ACO_Name, risk_group, ROUND(distance, 3) AS distance
FROM mosaic_peers
ORDER BY distance;

-- ============================================================
-- PART 3. Balance check: are the peers really similar to Mosaic?
-- ============================================================
-- Compares Mosaic with the MEDIAN of its 25 peers and of all ACOs (PY2025).
-- Good matching = the peer median is much closer to Mosaic than the all-ACO median.
WITH base AS (
  SELECT ACO_ID, N_AB, risk_wtd, Perc_Dual, pct_75plus
  FROM v_aco_metrics WHERE perf_year = 2025
),
grouped AS (
  SELECT 'Mosaic' AS grp, b.* FROM base b WHERE ACO_ID = 'A5033'
  UNION ALL
  SELECT 'Peers', b.* FROM base b JOIN mosaic_peers p ON p.ACO_ID = b.ACO_ID
  UNION ALL
  SELECT 'All ACOs', b.* FROM base b
),
long_form AS (
  SELECT grp, '1. Patients (N_AB)'      AS variable, N_AB       AS val FROM grouped
  UNION ALL SELECT grp, '2. Weighted risk score',  risk_wtd   FROM grouped
  UNION ALL SELECT grp, '3. % dual eligible',      Perc_Dual  FROM grouped
  UNION ALL SELECT grp, '4. % aged 75+',           pct_75plus FROM grouped
),
ranked AS (
  SELECT grp, variable, val,
         ROW_NUMBER() OVER (PARTITION BY grp, variable ORDER BY val) AS rn,
         COUNT(*)     OVER (PARTITION BY grp, variable)              AS n
  FROM long_form WHERE val IS NOT NULL
),
medians AS (
  SELECT grp, variable, AVG(val) AS median_val
  FROM ranked
  WHERE rn IN (FLOOR((n + 1) / 2), CEIL((n + 1) / 2))
  GROUP BY grp, variable
)
SELECT variable,
       ROUND(MAX(CASE WHEN grp = 'Mosaic'   THEN median_val END), 3) AS mosaic,
       ROUND(MAX(CASE WHEN grp = 'Peers'    THEN median_val END), 3) AS peer_median,
       ROUND(MAX(CASE WHEN grp = 'All ACOs' THEN median_val END), 3) AS all_aco_median
FROM medians
GROUP BY variable
ORDER BY variable;
