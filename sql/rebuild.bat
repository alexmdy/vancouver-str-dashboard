@echo off
rem Rebuilds the vancouver_str database from scratch: drop + create tables, load all CSVs, create views, run checks.
rem Double-click it, type your Postgres password and output is saved to build_log.txt
cd /d "%~dp0"
"C:\Program Files\PostgreSQL\19\bin\psql.exe" -U postgres -d vancouver_str -v ON_ERROR_STOP=1 ^
  -f 01_create_tables.sql ^
  -f 02_load.sql ^
  -f 04_area_summary.sql ^
  -f 05_unit_rank.sql ^
  -f 06_monthly_revenue.sql ^
  -c "SELECT 'units' AS tbl, COUNT(*) FROM units UNION ALL SELECT 'comparables', COUNT(*) FROM comparables UNION ALL SELECT 'area_costs', COUNT(*) FROM area_costs UNION ALL SELECT 'seasonality', COUNT(*) FROM seasonality UNION ALL SELECT 'sims', COUNT(*) FROM sims UNION ALL SELECT 'sensitivity', COUNT(*) FROM sensitivity;" ^
  -c "SELECT (SELECT COUNT(*) FROM units WHERE bedrooms IS NULL) AS units_null_bedrooms, (SELECT COUNT(*) FROM units WHERE yield_hybrid IS NULL) AS units_null_yield, (SELECT COUNT(*) FROM comparables WHERE bedrooms IS NULL) AS comps_null_bedrooms;" ^
  -c "SELECT ROUND(PERCENTILE_CONT(0.1) WITHIN GROUP (ORDER BY yield)::numeric, 4) AS p10, ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY yield)::numeric, 4) AS p50, ROUND(PERCENTILE_CONT(0.9) WITHIN GROUP (ORDER BY yield)::numeric, 4) AS p90 FROM sims;" ^
  -c "SELECT COUNT(*) AS area_summary_rows FROM v_area_summary;" ^
  -c "SELECT local_area, segment, n_units, n_with_yield, ROUND(median_yield::numeric, 4) AS median_yield FROM v_area_summary WHERE local_area IN ('Downtown', 'Strathcona') ORDER BY local_area, segment;" ^
  -c "SELECT segment, area_rank, local_area, n_with_yield, ROUND(median_yield::numeric, 4) AS median_yield FROM v_area_summary WHERE area_rank IS NOT NULL ORDER BY segment, area_rank;" ^
  -c "SELECT COUNT(*) AS unit_rank_rows, COUNT(yield_rank) AS ranked_units FROM v_unit_rank;" ^
  -c "SELECT id, local_area, segment, ROUND(yield_hybrid, 4) AS yield_hybrid, yield_rank FROM v_unit_rank WHERE yield_rank = 1 AND local_area IN ('Downtown', 'Strathcona') ORDER BY local_area, segment;" ^
  -c "SELECT COUNT(*) AS monthly_revenue_rows FROM v_monthly_revenue;" ^
  -c "SELECT local_area, segment, month, operating_mode, ROUND(str_revenue::numeric, 2) AS str_revenue, ROUND(hybrid_revenue::numeric, 2) AS hybrid_revenue FROM v_monthly_revenue WHERE local_area = 'Downtown' AND segment = 'condo_1-2br' AND month IN (1, 7, 11) ORDER BY month;" ^
  > build_log.txt 2>&1
type build_log.txt
pause
