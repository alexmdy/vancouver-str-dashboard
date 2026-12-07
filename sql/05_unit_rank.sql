CREATE OR REPLACE VIEW v_unit_rank AS
SELECT id,
local_area,
segment,
yield_hybrid,
CASE
WHEN yield_hybrid IS NULL THEN NULL 
ELSE RANK()
OVER(PARTITION BY segment, local_area
ORDER BY yield_hybrid DESC NULLS LAST)
END AS yield_rank
FROM units;