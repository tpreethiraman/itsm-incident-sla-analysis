/* =============================================================
   01_create_tables.sql
   Creates the database objects for the ITSM Incident & SLA project.
   Platform: Microsoft SQL Server (T-SQL)
   ============================================================= */

-- CREATE DATABASE ITSM_Analytics;
-- GO
-- USE ITSM_Analytics;
-- GO

/* Staging table: raw CSV lands here exactly as-is (all text),
   so nothing fails on load and data quality can be checked first. */
DROP TABLE IF EXISTS stg_incidents;
CREATE TABLE stg_incidents (
    incident_id       VARCHAR(20),
    opened_at         VARCHAR(30),
    resolved_at       VARCHAR(30),
    priority          VARCHAR(5),
    category          VARCHAR(50),
    subcategory       VARCHAR(50),
    assignment_group  VARCHAR(50),
    channel           VARCHAR(20),
    status            VARCHAR(20),
    reopened          VARCHAR(5),
    csat_score        VARCHAR(5)
);

/* Lookup table: SLA target hours by priority */
DROP TABLE IF EXISTS dim_sla_targets;
CREATE TABLE dim_sla_targets (
    priority          VARCHAR(5)  NOT NULL PRIMARY KEY,
    priority_name     VARCHAR(20) NOT NULL,
    sla_target_hours  INT         NOT NULL
);

/* Clean fact table used for analysis and Power BI */
DROP TABLE IF EXISTS fact_incidents;
CREATE TABLE fact_incidents (
    incident_id       VARCHAR(20)  NOT NULL PRIMARY KEY,
    opened_at         DATETIME2    NOT NULL,
    resolved_at       DATETIME2    NULL,
    opened_date       DATE         NOT NULL,
    priority          VARCHAR(5)   NOT NULL,
    category          VARCHAR(50)  NOT NULL,
    subcategory       VARCHAR(50)  NOT NULL,
    assignment_group  VARCHAR(50)  NOT NULL,
    channel           VARCHAR(20)  NOT NULL,
    status            VARCHAR(20)  NOT NULL,
    is_reopened       INT          NOT NULL,
    csat_score        INT          NULL,
    resolution_hours  DECIMAL(10,2) NULL,
    sla_target_hours  INT          NOT NULL,
    sla_met           INT          NULL      -- 1 = met, 0 = breached, NULL = still open
);
