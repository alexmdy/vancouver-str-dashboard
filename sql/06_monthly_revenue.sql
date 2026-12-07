CREATE OR REPLACE VIEW v_monthly_revenue AS
WITH area_typical AS (
    SELECT local_area,segment,
	PERCENTILE_CONT(0.5) WITHIN GROUP
	(ORDER BY rev_str) AS median_rev_str,
	PERCENTILE_CONT(0.5) WITHIN GROUP
	(ORDER BY mtr_rent) AS median_mtr_rent
	FROM units
	GROUP BY local_area, segment
	
)
SELECT local_area,
		segment,
		seasonality.month,
		(median_rev_str*revenue_share)
		AS str_revenue,
		CASE
			WHEN seasonality.month BETWEEN 5 AND 10
			THEN 'nightly'
			ELSE 'furnished'
		END AS operating_mode,
		CASE
			WHEN seasonality.month BETWEEN 5 AND 10
			THEN median_rev_str*revenue_share
			ELSE median_mtr_rent
		END AS hybrid_revenue
FROM area_typical CROSS JOIN seasonality;
