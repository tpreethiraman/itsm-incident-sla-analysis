/* =============================================================
   02_load_data.sql
   Loads the CSV files into SQL Server.
   Update the file paths to where you saved the /data folder.
   (Alternative: in SSMS, right-click the database >
    Tasks > Import Flat File, and load each CSV.)
   ============================================================= */

BULK INSERT stg_incidents
FROM 'C:\ITSM_Project\data\incidents.csv'
WITH (
    FIRSTROW = 2,               -- skip header row
    FIELDTERMINATOR = ',',
    ROWTERMINATOR = '0x0a',
    TABLOCK
);

INSERT INTO dim_sla_targets (priority, priority_name, sla_target_hours)
VALUES ('P1', 'Critical', 4),
       ('P2', 'High',     8),
       ('P3', 'Medium',  24),
       ('P4', 'Low',     72);

-- Quick check
SELECT COUNT(*) AS staged_rows FROM stg_incidents;
