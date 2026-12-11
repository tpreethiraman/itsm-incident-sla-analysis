-- Show which version of MySQL is installed.
-- We need 8.0 or higher, because later we use ROW_NUMBER()
-- other versions below that wont support Window functions

SELECT VERSION();   -- should be 8.0 or higher

-- Create a new, empty database named itsm_project

CREATE DATABASE itsm_project;

-- Tell MySQL to use this database from now on

USE itsm_project;


-- Created a table according to the CSV file columns

 CREATE TABLE incident_log_raw (
  number VARCHAR(100), 
  incident_state VARCHAR(100), 
  active VARCHAR(100),
  reassignment_count VARCHAR(100),
  reopen_count VARCHAR(100), 
  sys_mod_count VARCHAR(100),
  made_sla VARCHAR(100),
  caller_id VARCHAR(100),
  opened_by VARCHAR(100),
  opened_at VARCHAR(100), 
  sys_created_by VARCHAR(100), 
  sys_created_at VARCHAR(100),
  sys_updated_by VARCHAR(100),
  sys_updated_at VARCHAR(100), 
  contact_type VARCHAR(100),
  location VARCHAR(100),
  category VARCHAR(100), 
  subcategory VARCHAR(100),
  u_symptom VARCHAR(100), 
  cmdb_ci VARCHAR(100), 
  impact VARCHAR(100),
  urgency VARCHAR(100), 
  priority VARCHAR(100),
  assignment_group VARCHAR(100),
  assigned_to VARCHAR(100),
  knowledge VARCHAR(100), 
  u_priority_confirmation VARCHAR(100),
  notify VARCHAR(100),
  problem_id VARCHAR(100), 
  rfc VARCHAR(100),
  vendor VARCHAR(100), 
  caused_by VARCHAR(100), 
  closed_code VARCHAR(100),
  resolved_by VARCHAR(100), 
  resolved_at VARCHAR(100),
  closed_at VARCHAR(100)
);

-- Turned on fast file loading 

SET GLOBAL local_infile = 1;

-- Loaded the CSV file to the MySQL server from local machine 

LOAD DATA LOCAL INFILE 'C:/Users/preet/OneDrive/Desktop/itsm-incident-data/incident_event_log.csv'
INTO TABLE incident_log_raw
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES;

-- 1. How many rows were loaded? Expect 141712.
SELECT COUNT(*) AS total_rows
FROM incident_log_raw;

-- 2. How many different incidents? Expect 24918.
SELECT COUNT(DISTINCT number) AS total_incidents
FROM incident_log_raw;

-- 3. Look at the first 10 rows. Do the columns line up correctly?
--    (number should look like INC0000045, made_sla should say true/false)
SELECT * 
FROM incident_log_raw 
LIMIT 10;

-- 4. Check the LAST column for a hidden character.
--    A date like 5/3/2016 12:00 has 14 characters.
--    If LENGTH shows one more than you can count, there's a hidden "\r" at the end.
SELECT closed_at, LENGTH(closed_at) AS len
FROM incident_log_raw
LIMIT 5;

-- Windows function Row number for the incident INC0000045
SELECT
  number,
  incident_state,
  sys_mod_count,
  -- Number the rows inside each incident (PARTITION BY number),
  -- starting with the highest sys_mod_count (the latest update) as 1
  ROW_NUMBER() OVER (
    PARTITION BY number
    ORDER BY CAST(sys_mod_count AS UNSIGNED) DESC
  ) AS rn
FROM incident_log_raw
WHERE number = 'INC0000045';

-- Created a new table for all the incidents which has rn as 1 

CREATE TABLE incidents_clean AS
SELECT
  number                               AS incident_id,
  incident_state                       AS final_state,
  contact_type,
  NULLIF(category, '?')                AS category,          -- '?' becomes a real NULL
  NULLIF(subcategory, '?')             AS subcategory,
  priority,
  NULLIF(assignment_group, '?')        AS assignment_group,
  CAST(reassignment_count AS UNSIGNED) AS reassignment_count, -- text to number
  CAST(reopen_count AS UNSIGNED)       AS reopen_count,
  CAST(sys_mod_count AS UNSIGNED)      AS update_count,
  IF(LOWER(made_sla) = 'true', 1, 0)   AS made_sla,           -- True/False to 1/0
  IF(LOWER(knowledge) = 'true', 1, 0)  AS used_knowledge,
  STR_TO_DATE(NULLIF(opened_at, '?'),   '%d/%m/%Y %H:%i') AS opened_at,   -- day/month dates
  STR_TO_DATE(NULLIF(resolved_at, '?'), '%d/%m/%Y %H:%i') AS resolved_at,
  STR_TO_DATE(NULLIF(closed_at, '?'),   '%d/%m/%Y %H:%i') AS closed_at
FROM (
  SELECT *,
         ROW_NUMBER() OVER (
           PARTITION BY number
           ORDER BY CAST(sys_mod_count AS UNSIGNED) DESC
         ) AS rn
  FROM incident_log_raw
) AS ranked
WHERE rn = 1;   -- keep only the latest row per incident

-- Check whether the table is loaded properly or not 

-- Should be 24918: one row per incident
SELECT COUNT(*) FROM incidents_clean;

-- Did the dates convert? Count the ones that are missing.
SELECT
  SUM(opened_at IS NULL)   AS missing_opened,
  SUM(resolved_at IS NULL) AS missing_resolved,
  SUM(closed_at IS NULL)   AS missing_closed
FROM incidents_clean;

-- Look at INC0000045 again: now just one row
SELECT * FROM incidents_clean WHERE incident_id = 'INC0000045';

-- What final state are the incidents with no resolved date in?
SELECT
  final_state,
  COUNT(*) AS incidents
FROM incidents_clean
WHERE resolved_at IS NULL
GROUP BY final_state
ORDER BY incidents DESC;

-- 1. Turn off "safe update mode" for this session.
--    Workbench blocks UPDATE on a whole table by default, to protect you from mistakes.
SET SQL_SAFE_UPDATES = 0;

-- 2. Add the two new, empty columns
ALTER TABLE incidents_clean
  ADD COLUMN resolution_hours DECIMAL(10,2),
  ADD COLUMN reassign_band VARCHAR(5);
  


-- 3. Fill them in
UPDATE incidents_clean
SET
  -- minutes between opened and resolved, divided by 60 = hours
  -- (if resolved_at is empty, the result is empty too: that's Option A)
  resolution_hours = TIMESTAMPDIFF(MINUTE, opened_at, resolved_at) / 60,
  -- 3 or more reassignments go into one group called '3+'
  reassign_band = IF(reassignment_count >= 3, '3+', CAST(reassignment_count AS CHAR));

-- 4. Turn safe update mode back on (good habit)
SET SQL_SAFE_UPDATES = 1;

-- How many incidents are in each reassignment group?
SELECT reassign_band, COUNT(*) AS incidents
FROM incidents_clean
GROUP BY reassign_band
ORDER BY reassign_band;

-- Any negative resolution times?
SELECT COUNT(*) AS negative_times
FROM incidents_clean
WHERE resolution_hours < 0;

SELECT
  reassign_band,
  COUNT(*) AS incidents,
  -- made_sla is 1 or 0, so the average = the share that met SLA
  ROUND(AVG(made_sla) * 100, 1) AS sla_met_pct,
  -- median is hard in MySQL, so we use the average for now
  ROUND(AVG(resolution_hours), 1) AS avg_resolution_hours
FROM incidents_clean
GROUP BY reassign_band
ORDER BY reassign_band;

SELECT
  priority,
  reassign_band,
  COUNT(*) AS incidents,
  ROUND(AVG(made_sla) * 100, 1) AS sla_met_pct
FROM incidents_clean
GROUP BY priority, reassign_band
ORDER BY priority, reassign_band;
