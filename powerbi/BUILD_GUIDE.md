# Power BI Build Guide

Step-by-step instructions to build the dashboard in Power BI Desktop.

## 1. Connect to the data

**Option A: SQL Server (recommended, shows your SQL skills)**
1. Run the SQL scripts `01` → `06` in SQL Server Management Studio.
2. In Power BI: **Get Data > SQL Server**, enter your server name and database `ITSM_Analytics`.
3. Select the view `vw_incidents_powerbi` and click **Transform Data**.

**Option B: CSV only**
1. **Get Data > Text/CSV** and load `data/incidents.csv`.
2. In Power Query, repeat the cleaning steps from `04_clean_transform.sql`:
   remove duplicates on `incident_id`, trim `subcategory`, capitalize `channel`,
   merge with `sla_targets.csv`, and add `resolution_hours` and `sla_met` columns.

## 2. Model

- Create the `Date` table and relationship (see `dax_measures.md`).
- Create an empty `_Measures` table (**Enter data**, then delete the column) and add all measures there.
- Format: `SLA Compliance %` and `Reopen Rate %` as percentage (1 decimal), `Avg CSAT` with 2 decimals.

## 3. Report pages

### Page 1: Executive Overview
| Visual | Fields |
|---|---|
| KPI cards (5) | Total Incidents, SLA Compliance %, Avg Resolution Hours, Avg CSAT, Open Incidents |
| Line + column chart | X: Date[Month] · Columns: Total Incidents · Line: SLA Compliance % |
| Clustered bar | Y: priority_name · X: SLA Compliance % (with SLA Color formatting) |
| Slicers | Date[Month], category, channel |

### Page 2: Team Performance
| Visual | Fields |
|---|---|
| Table / matrix | assignment_group · Total Incidents · SLA Compliance % · Avg Resolution Hours · Reopen Rate % |
| Bar chart | Y: assignment_group · X: SLA Breaches |
| Matrix heatmap | Rows: assignment_group · Columns: priority · Values: Avg Resolution Hours (background color scale) |

### Page 3: Root Cause and Demand
| Visual | Fields |
|---|---|
| Bar chart | Y: subcategory (Top N = 10 by Total Incidents) · X: Total Incidents |
| Scatter chart | Values: subcategory · X: Total Incidents · Y: Reopen Rate % |
| Column chart | X: Date[Day of Week] · Y: Avg Incidents per Day |
| Column chart | X: opened_hour · Y: Total Incidents |
| Donut | Legend: channel · Values: Total Incidents |

## 4. Finishing touches

- Add a title and a one-line "key takeaway" text box on each page.
- Use one consistent color theme (**View > Themes**).
- Export screenshots of each page into the `images/` folder:
  `dashboard_overview.png`, `dashboard_teams.png`, `dashboard_rootcause.png`.
- Save the `.pbix` file in this `powerbi/` folder and upload it to GitHub.
