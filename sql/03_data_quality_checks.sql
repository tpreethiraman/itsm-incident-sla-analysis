/* =============================================================
   03_data_quality_checks.sql
   Profile the raw data BEFORE cleaning it.
   Each query answers: "Can I trust this column?"
   ============================================================= */

-- 1. Duplicate incident IDs
SELECT incident_id, COUNT(*) AS times_found
FROM stg_incidents
GROUP BY incident_id
HAVING COUNT(*) > 1
ORDER BY times_found DESC;

-- 2. Inconsistent text values (e.g. 'EMAIL' vs 'Email')
SELECT channel, COUNT(*) AS row_count
FROM stg_incidents
GROUP BY channel
ORDER BY channel;

-- 3. Leading / trailing spaces
SELECT COUNT(*) AS subcategories_with_extra_spaces
FROM stg_incidents
WHERE subcategory <> LTRIM(RTRIM(subcategory));

-- 4. Missing values in key columns
SELECT
    SUM(CASE WHEN opened_at   IS NULL OR opened_at   = '' THEN 1 ELSE 0 END) AS missing_opened_at,
    SUM(CASE WHEN resolved_at IS NULL OR resolved_at = '' THEN 1 ELSE 0 END) AS missing_resolved_at,
    SUM(CASE WHEN csat_score  IS NULL OR csat_score  = '' THEN 1 ELSE 0 END) AS missing_csat
FROM stg_incidents;

-- 5. Missing resolved_at should only happen for open tickets
SELECT status, COUNT(*) AS row_count
FROM stg_incidents
WHERE resolved_at IS NULL OR resolved_at = ''
GROUP BY status;

-- 6. Resolved before opened? (should return 0)
SELECT COUNT(*) AS invalid_time_order
FROM stg_incidents
WHERE resolved_at <> ''
  AND TRY_CAST(resolved_at AS DATETIME2) < TRY_CAST(opened_at AS DATETIME2);

-- 7. Priorities that don't exist in the SLA table (should return 0 rows)
SELECT DISTINCT s.priority
FROM stg_incidents s
LEFT JOIN dim_sla_targets t ON s.priority = t.priority
WHERE t.priority IS NULL;
