-- regular join on only local_area
SELECT COUNT(*), COUNT(DISTINCT units.id)
FROM units
JOIN area_costs ON units.local_area = area_costs.local_area;

-- regular join on local_area and segment
SELECT COUNT(*), COUNT(DISTINCT units.id)
FROM units
JOIN area_costs ON (units.local_area = area_costs.local_area
AND units.segment = area_costs.segment);

-- left join on local_area and segment
SELECT COUNT(*), COUNT(DISTINCT units.id)
FROM units
LEFT JOIN area_costs ON (units.local_area = area_costs.local_area
AND units.segment = area_costs.segment);