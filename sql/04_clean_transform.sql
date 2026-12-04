/* =============================================================
   04_clean_transform.sql
   Cleans the staging data and loads fact_incidents:
   - removes duplicate incidents
   - trims spaces and standardizes text casing
   - converts text to proper data types
   - calculates resolution time and SLA status
   ============================================================= */

TRUNCATE TABLE fact_incidents;

WITH deduped AS (
    SELECT *,
           ROW_NUMBER() OVER (PARTITION BY incident_id ORDER BY opened_at) AS rn
    FROM stg_incidents
),
cleaned AS (
    SELECT
        LTRIM(RTRIM(incident_id))                              AS incident_id,
        CAST(opened_at AS DATETIME2)                           AS opened_at,
        TRY_CAST(NULLIF(resolved_at, '') AS DATETIME2)         AS resolved_at,
        UPPER(LTRIM(RTRIM(priority)))                          AS priority,
        LTRIM(RTRIM(category))                                 AS category,
        LTRIM(RTRIM(subcategory))                              AS subcategory,
        LTRIM(RTRIM(assignment_group))                         AS assignment_group,
        -- 'EMAIL' -> 'Email'
        CONCAT(UPPER(LEFT(LTRIM(RTRIM(channel)), 1)),
               LOWER(SUBSTRING(LTRIM(RTRIM(channel)), 2, 50))) AS channel,
        LTRIM(RTRIM(status))                                   AS status,
        CAST(reopened AS INT)                                  AS is_reopened,
        TRY_CAST(NULLIF(csat_score, '') AS INT)                AS csat_score
    FROM deduped
    WHERE rn = 1
)
INSERT INTO fact_incidents (
    incident_id, opened_at, resolved_at, opened_date, priority, category,
    subcategory, assignment_group, channel, status, is_reopened, csat_score,
    resolution_hours, sla_target_hours, sla_met
)
SELECT
    c.incident_id,
    c.opened_at,
    c.resolved_at,
    CAST(c.opened_at AS DATE)                                       AS opened_date,
    c.priority,
    c.category,
    c.subcategory,
    c.assignment_group,
    c.channel,
    c.status,
    c.is_reopened,
    c.csat_score,
    CAST(DATEDIFF(MINUTE, c.opened_at, c.resolved_at) / 60.0
         AS DECIMAL(10,2))                                          AS resolution_hours,
    t.sla_target_hours,
    CASE
        WHEN c.resolved_at IS NULL THEN NULL
        WHEN DATEDIFF(MINUTE, c.opened_at, c.resolved_at) <= t.sla_target_hours * 60 THEN 1
        ELSE 0
    END                                                             AS sla_met
FROM cleaned c
JOIN dim_sla_targets t ON c.priority = t.priority;

-- Confirm: duplicates removed, row count matches distinct IDs
SELECT COUNT(*) AS fact_rows,
       (SELECT COUNT(DISTINCT incident_id) FROM stg_incidents) AS distinct_ids
FROM fact_incidents;
