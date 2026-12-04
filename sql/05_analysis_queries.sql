/* =============================================================
   05_analysis_queries.sql
   Business questions a Service Delivery Manager would ask.
   ============================================================= */

-- Q1. Overall KPIs: volume, SLA compliance, average resolution time, CSAT
SELECT
    COUNT(*)                                                    AS total_incidents,
    SUM(CASE WHEN status = 'Open' THEN 1 ELSE 0 END)            AS open_incidents,
    CAST(100.0 * AVG(CAST(sla_met AS DECIMAL(5,2))) AS DECIMAL(5,1)) AS sla_compliance_pct,
    CAST(AVG(resolution_hours) AS DECIMAL(10,1))                AS avg_resolution_hours,
    CAST(AVG(CAST(csat_score AS DECIMAL(5,2))) AS DECIMAL(3,2)) AS avg_csat
FROM fact_incidents;

-- Q2. SLA compliance by priority: are we meeting targets for critical tickets?
SELECT
    f.priority,
    t.priority_name,
    COUNT(*)                                                    AS incidents,
    SUM(CASE WHEN f.sla_met = 0 THEN 1 ELSE 0 END)              AS sla_breaches,
    CAST(100.0 * AVG(CAST(f.sla_met AS DECIMAL(5,2))) AS DECIMAL(5,1)) AS sla_compliance_pct
FROM fact_incidents f
JOIN dim_sla_targets t ON f.priority = t.priority
GROUP BY f.priority, t.priority_name
ORDER BY f.priority;

-- Q3. Which assignment groups breach SLA most often?
SELECT
    assignment_group,
    COUNT(*)                                                    AS incidents,
    CAST(100.0 * AVG(CAST(sla_met AS DECIMAL(5,2))) AS DECIMAL(5,1)) AS sla_compliance_pct,
    CAST(AVG(resolution_hours) AS DECIMAL(10,1))                AS avg_resolution_hours
FROM fact_incidents
GROUP BY assignment_group
ORDER BY sla_compliance_pct ASC;

-- Q4. Monthly trend: volume and SLA compliance over time
SELECT
    DATEFROMPARTS(YEAR(opened_date), MONTH(opened_date), 1)    AS month_start,
    COUNT(*)                                                    AS incidents,
    CAST(100.0 * AVG(CAST(sla_met AS DECIMAL(5,2))) AS DECIMAL(5,1)) AS sla_compliance_pct
FROM fact_incidents
GROUP BY DATEFROMPARTS(YEAR(opened_date), MONTH(opened_date), 1)
ORDER BY month_start;

-- Q5. Busiest days of the week (staffing question)
SELECT
    DATENAME(WEEKDAY, opened_date)                              AS day_of_week,
    COUNT(*)                                                    AS incidents,
    CAST(COUNT(*) * 1.0
         / COUNT(DISTINCT opened_date) AS DECIMAL(6,1))         AS avg_incidents_per_day
FROM fact_incidents
GROUP BY DATENAME(WEEKDAY, opened_date)
ORDER BY avg_incidents_per_day DESC;

-- Q6. Root cause: top 10 recurring issues (subcategory) and their reopen rate
SELECT TOP 10
    category,
    subcategory,
    COUNT(*)                                                    AS incidents,
    CAST(100.0 * AVG(CAST(is_reopened AS DECIMAL(5,2))) AS DECIMAL(5,1)) AS reopen_rate_pct
FROM fact_incidents
GROUP BY category, subcategory
ORDER BY incidents DESC;

-- Q7. Problem candidates: subcategories reopened far more than average
WITH stats AS (
    SELECT subcategory,
           COUNT(*) AS incidents,
           AVG(CAST(is_reopened AS DECIMAL(5,2))) AS reopen_rate
    FROM fact_incidents
    GROUP BY subcategory
)
SELECT subcategory,
       incidents,
       CAST(100.0 * reopen_rate AS DECIMAL(5,1)) AS reopen_rate_pct
FROM stats
WHERE reopen_rate > 1.5 * (SELECT AVG(CAST(is_reopened AS DECIMAL(5,2))) FROM fact_incidents)
ORDER BY reopen_rate DESC;

-- Q8. Does breaching SLA hurt customer satisfaction?
SELECT
    CASE sla_met WHEN 1 THEN 'SLA Met' WHEN 0 THEN 'SLA Breached' END AS sla_status,
    COUNT(csat_score)                                           AS surveys,
    CAST(AVG(CAST(csat_score AS DECIMAL(5,2))) AS DECIMAL(3,2)) AS avg_csat
FROM fact_incidents
WHERE sla_met IS NOT NULL
GROUP BY sla_met;

-- Q9. Rank assignment groups by average resolution time within each priority
SELECT priority, assignment_group, avg_resolution_hours, speed_rank
FROM (
    SELECT priority,
           assignment_group,
           CAST(AVG(resolution_hours) AS DECIMAL(10,1)) AS avg_resolution_hours,
           RANK() OVER (PARTITION BY priority ORDER BY AVG(resolution_hours)) AS speed_rank
    FROM fact_incidents
    WHERE resolution_hours IS NOT NULL
    GROUP BY priority, assignment_group
) ranked
ORDER BY priority, speed_rank;
