CREATE OR REPLACE VIEW v_area_summary AS
WITH summary AS(
SELECT local_area,
segment,
COUNT(*) AS n_units,
COUNT(yield_hybrid) AS n_with_yield,
PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY yield_hybrid) AS median_yield,
PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY price) AS median_price
FROM units
GROUP BY local_area, segment
)
SELECT *,
		CASE
		WHEN n_with_yield < 20 THEN NULL
		ELSE RANK() OVER(PARTITION BY segment, n_with_yield >= 20
							ORDER BY median_yield DESC NULLS LAST)
		END AS area_rank
FROM summary;