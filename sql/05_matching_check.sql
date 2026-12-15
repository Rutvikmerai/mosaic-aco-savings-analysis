-- 05_matching_check.sql
-- Tests a second matching version (B) and compares balance with version A
-- using standardized differences (SMD). Rule of thumb: |SMD| < 0.25 acceptable,
-- |SMD| < 0.10 very good. Safe to run again.
USE mosaic_aco;

-- ============================================================
-- PART 1. Version B: risk score and % dual eligible count double
-- (they drive cost more directly than size or age)
-- ============================================================
DROP TABLE IF EXISTS mosaic_peers_b;
CREATE TABLE mosaic_peers_b AS
SELECT z.ACO_ID, z.ACO_Name, z.risk_group,
       SQRT( 1 * POW(z.z_size - m.z_size, 2)
           + 2 * POW(z.z_risk - m.z_risk, 2)
           + 2 * POW(z.z_dual - m.z_dual, 2)
           + 1 * POW(z.z_age  - m.z_age,  2) ) AS distance
FROM v_match_2025 z
JOIN v_match_2025 m
  ON m.ACO_ID = 'A5033'
 AND z.risk_group = m.risk_group
WHERE z.ACO_ID <> 'A5033'
ORDER BY distance
LIMIT 25;

-- ============================================================
-- PART 2. Balance: standardized difference (SMD) for A and B
-- SMD = (Mosaic value - peer average) / standard deviation of all two-sided ACOs
-- Positive = Mosaic is higher than its peers
-- ============================================================
WITH base AS (
  SELECT ACO_ID, log_size, risk_wtd, Perc_Dual, pct_75plus
  FROM v_aco_metrics
  WHERE perf_year = 2025 AND risk_group = 'Two-Sided'
    AND risk_wtd IS NOT NULL AND Perc_Dual IS NOT NULL AND pct_75plus IS NOT NULL
),
sd AS (
  SELECT STDDEV_POP(log_size) s_size, STDDEV_POP(risk_wtd) s_risk,
         STDDEV_POP(Perc_Dual) s_dual, STDDEV_POP(pct_75plus) s_age
  FROM base
),
mos AS (SELECT * FROM base WHERE ACO_ID = 'A5033'),
pa AS (
  SELECT AVG(b.log_size) a_size, AVG(b.risk_wtd) a_risk, AVG(b.Perc_Dual) a_dual, AVG(b.pct_75plus) a_age
  FROM base b JOIN mosaic_peers p ON p.ACO_ID = b.ACO_ID
),
pb AS (
  SELECT AVG(b.log_size) a_size, AVG(b.risk_wtd) a_risk, AVG(b.Perc_Dual) a_dual, AVG(b.pct_75plus) a_age
  FROM base b JOIN mosaic_peers_b p ON p.ACO_ID = b.ACO_ID
),
allb AS (
  SELECT AVG(log_size) a_size, AVG(risk_wtd) a_risk, AVG(Perc_Dual) a_dual, AVG(pct_75plus) a_age
  FROM base
)
SELECT '1. Size (log patients)' AS variable,
       ROUND((mos.log_size - allb.a_size) / sd.s_size, 2) AS smd_vs_all_acos,
       ROUND((mos.log_size - pa.a_size)   / sd.s_size, 2) AS smd_version_a,
       ROUND((mos.log_size - pb.a_size)   / sd.s_size, 2) AS smd_version_b
FROM mos, pa, pb, allb, sd
UNION ALL
SELECT '2. Weighted risk score',
       ROUND((mos.risk_wtd - allb.a_risk) / sd.s_risk, 2),
       ROUND((mos.risk_wtd - pa.a_risk)   / sd.s_risk, 2),
       ROUND((mos.risk_wtd - pb.a_risk)   / sd.s_risk, 2)
FROM mos, pa, pb, allb, sd
UNION ALL
SELECT '3. % dual eligible',
       ROUND((mos.Perc_Dual - allb.a_dual) / sd.s_dual, 2),
       ROUND((mos.Perc_Dual - pa.a_dual)   / sd.s_dual, 2),
       ROUND((mos.Perc_Dual - pb.a_dual)   / sd.s_dual, 2)
FROM mos, pa, pb, allb, sd
UNION ALL
SELECT '4. % aged 75+',
       ROUND((mos.pct_75plus - allb.a_age) / sd.s_age, 2),
       ROUND((mos.pct_75plus - pa.a_age)   / sd.s_age, 2),
       ROUND((mos.pct_75plus - pb.a_age)   / sd.s_age, 2)
FROM mos, pa, pb, allb, sd;

-- ============================================================
-- PART 3. Version B peer list, with a flag for ACOs also in version A
-- ============================================================
SELECT ROW_NUMBER() OVER (ORDER BY b.distance) AS peer_rank,
       b.ACO_ID, b.ACO_Name, ROUND(b.distance, 3) AS distance,
       CASE WHEN a.ACO_ID IS NOT NULL THEN 'yes' ELSE 'no' END AS also_in_version_a
FROM mosaic_peers_b b
LEFT JOIN mosaic_peers a ON a.ACO_ID = b.ACO_ID
ORDER BY b.distance;
