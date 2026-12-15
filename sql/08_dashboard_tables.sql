-- 08_dashboard_tables.sql
-- Phase 6: builds clean, readable tables for Power BI (names start with dash_).
-- After running, export each dash_ table to CSV in data\clean\. Safe to run again.
USE mosaic_aco;

-- ============================================================
-- 1. dash_mosaic_trend: Mosaic's yearly results, with public figures for validation
-- Public figures: Henry Ford Health news releases (PY2024: $27.2M at 4.5%;
-- PY2025: $34.1M generated, $25.1M kept).
-- ============================================================
DROP TABLE IF EXISTS dash_mosaic_trend;
CREATE TABLE dash_mosaic_trend AS
SELECT perf_year,
       ACO_Name                             AS aco_name_in_file,
       N_AB                                 AS patients,
       ROUND(ABtotBnchmk)                   AS benchmark,
       ROUND(ABtotExp)                      AS total_spending,
       ROUND(GenSaveLoss)                   AS savings_generated,
       ROUND(EarnSaveLoss)                  AS savings_earned,
       ROUND(Sav_rate, 2)                   AS savings_rate_pct,
       ROUND(QualScore, 2)                  AS quality_score,
       ROUND(risk_wtd, 3)                   AS risk_score,
       ROUND(Per_Capita_Exp_TOTAL_PY)       AS spending_per_patient,
       ROUND(risk_adj_spend)                AS risk_adj_spending_per_patient,
       ROUND(Perc_Dual, 2)                  AS pct_dual_eligible,
       CASE perf_year WHEN 2024 THEN 27200000 WHEN 2025 THEN 34100000 END AS public_savings_announced,
       CASE perf_year WHEN 2024 THEN 4.5 END AS public_savings_rate_announced
FROM v_aco_metrics_adj
WHERE ACO_ID = 'A5033'
ORDER BY perf_year;

-- ============================================================
-- 2. dash_peer_values: Mosaic + 25 peers, every measure, PY2025
-- (for the "Mosaic vs each peer" bar chart)
-- ============================================================
DROP TABLE IF EXISTS dash_peer_values;
CREATE TABLE dash_peer_values AS
SELECT l.measure,
       l.ACO_ID,
       COALESCE(a.ACO_Name, l.ACO_ID)        AS aco_name,
       CASE WHEN l.ACO_ID = 'A5033' THEN 1 ELSE 0 END AS is_mosaic,
       CASE WHEN l.ACO_ID = 'A5033' THEN 'Mosaic ACO' ELSE 'Peer' END AS aco_group,
       ROUND(l.adj_val, 2)                   AS value
FROM v_measures_long l
JOIN aco_panel a ON a.ACO_ID = l.ACO_ID AND a.perf_year = l.perf_year
WHERE l.perf_year = 2025
  AND l.adj_val IS NOT NULL
  AND (l.ACO_ID = 'A5033' OR l.ACO_ID IN (SELECT ACO_ID FROM mosaic_peers));

-- ============================================================
-- 3. dash_gap_2025: the gap table, rounded, with a sort order for flags
-- ============================================================
DROP TABLE IF EXISTS dash_gap_2025;
CREATE TABLE dash_gap_2025 AS
SELECT measure, label, category, direction, risk_adjusted, flag,
       CASE flag WHEN 'Opportunity' THEN 1
                 WHEN 'Above median (not significant)' THEN 2
                 WHEN 'Below median (not significant)' THEN 2
                 WHEN 'In line' THEN 3
                 WHEN 'Strength' THEN 4
                 ELSE 5 END                  AS flag_order,
       ROUND(mosaic_value, 2)                AS mosaic,
       ROUND(peer_median, 2)                 AS peer_median,
       ROUND(ci_low, 2)                      AS ci_low,
       ROUND(ci_high, 2)                     AS ci_high,
       ROUND(peer_p25, 2)                    AS peer_p25,
       ROUND(gap_pct, 1)                     AS gap_pct,
       ROUND(pct_peers_below_mosaic)         AS pct_peers_below_mosaic,
       sort_order
FROM gap_2025;

-- ============================================================
-- 4. dash_gap_trend: Mosaic vs peer median by year
-- ============================================================
DROP TABLE IF EXISTS dash_gap_trend;
CREATE TABLE dash_gap_trend AS
SELECT perf_year, measure, label, category,
       ROUND(mosaic_value, 2) AS mosaic,
       ROUND(peer_median, 2)  AS peer_median,
       n_peers
FROM gap_trend;

-- ============================================================
-- 5. dash_savings_pathways: one row per pathway (for the scenario slider)
-- ============================================================
DROP TABLE IF EXISTS dash_savings_pathways;
CREATE TABLE dash_savings_pathways AS
SELECT pathway_id, pathway, unit,
       ROUND(events_gap)                                   AS gap_vs_peer_median,
       ROUND(cost_per_event)                               AS cost_per_event,
       ROUND(GREATEST(events_gap, 0) * cost_per_event)      AS savings_full_gap,
       ROUND(GREATEST(events_gap_low, 0) * cost_per_event)  AS savings_low,
       ROUND(GREATEST(events_gap_high, 0) * cost_per_event) AS savings_high,
       ROUND(GREATEST(events_gap_stretch, 0) * cost_per_event) AS savings_stretch
FROM savings_pathways;

-- ============================================================
-- 6. dash_peers: the 25 peers with match distance
-- ============================================================
DROP TABLE IF EXISTS dash_peers;
CREATE TABLE dash_peers AS
SELECT ROW_NUMBER() OVER (ORDER BY distance) AS peer_rank,
       ACO_ID, ACO_Name AS aco_name, risk_group, ROUND(distance, 3) AS match_distance
FROM mosaic_peers;

-- Check: row counts of the six dashboard tables
SELECT 'dash_mosaic_trend' AS table_name, COUNT(*) AS n_rows FROM dash_mosaic_trend
UNION ALL SELECT 'dash_peer_values',      COUNT(*) FROM dash_peer_values
UNION ALL SELECT 'dash_gap_2025',         COUNT(*) FROM dash_gap_2025
UNION ALL SELECT 'dash_gap_trend',        COUNT(*) FROM dash_gap_trend
UNION ALL SELECT 'dash_savings_pathways', COUNT(*) FROM dash_savings_pathways
UNION ALL SELECT 'dash_peers',            COUNT(*) FROM dash_peers;
