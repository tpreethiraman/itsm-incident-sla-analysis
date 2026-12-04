/* =============================================================
   06_powerbi_view.sql
   The view Power BI connects to. Keeping business logic in SQL
   means the dashboard and any SQL report always agree.
   ============================================================= */

CREATE OR ALTER VIEW vw_incidents_powerbi AS
SELECT
    f.incident_id,
    f.opened_at,
    f.resolved_at,
    f.opened_date,
    f.priority,
    t.priority_name,
    f.category,
    f.subcategory,
    f.assignment_group,
    f.channel,
    f.status,
    f.is_reopened,
    f.csat_score,
    f.resolution_hours,
    f.sla_target_hours,
    f.sla_met,
    CASE f.sla_met WHEN 1 THEN 'Met' WHEN 0 THEN 'Breached' ELSE 'Open' END AS sla_status,
    DATEPART(HOUR, f.opened_at) AS opened_hour
FROM fact_incidents f
JOIN dim_sla_targets t ON f.priority = t.priority;
