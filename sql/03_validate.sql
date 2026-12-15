-- 03_validate.sql
-- Trust checks before any analysis.
USE mosaic_aco;

-- 1. Mosaic across all four years (compare with public announcements:
--    PY2024 = $27.2M shared savings at a 4.5% savings rate; PY2025 = $34.1M)
SELECT perf_year, ACO_ID, ACO_Name, N_AB, Current_Track, Risk_Model,
       ABtotBnchmk, ABtotExp, BnchmkMinExp, GenSaveLoss, Sav_rate,
       EarnSaveLoss, FinalShareRate, QualScore
FROM aco_panel
WHERE ACO_ID = 'A5033'
ORDER BY perf_year;

-- 2. Did savings math hold? BnchmkMinExp should equal ABtotBnchmk - ABtotExp
SELECT perf_year,
       SUM(ABS(BnchmkMinExp - (ABtotBnchmk - ABtotExp)) > 1) AS rows_not_matching,
       COUNT(*) AS n_acos
FROM aco_panel
GROUP BY perf_year;

-- 3. How many blanks (NULLs) in key columns, by year
SELECT perf_year,
       SUM(Sav_rate IS NULL)      AS null_sav_rate,
       SUM(QualScore IS NULL)     AS null_qual,
       SUM(CapAnn_SNF IS NULL)    AS null_snf_spend,
       SUM(P_EDV_Vis IS NULL)     AS null_er_visits,
       SUM(Measure_479 IS NULL)   AS null_readmit,
       SUM(CMS_HCC_RiskScore_AGND_PY IS NULL) AS null_risk
FROM aco_panel
GROUP BY perf_year;

-- 4. Is Sav_rate stored as a percent (4.5) or a fraction (0.045)?
SELECT perf_year, MIN(Sav_rate), AVG(Sav_rate), MAX(Sav_rate)
FROM aco_panel
GROUP BY perf_year;
