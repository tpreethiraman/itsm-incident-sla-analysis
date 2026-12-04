# IT Service Desk Incident & SLA Analysis | SQL + Power BI

An end-to-end analytics project that turns a year of IT service desk tickets into insights a Service Delivery Manager can act on: where SLAs are being missed, which teams need support, and which recurring issues should become problem tickets.

I spent 5+ years working in ITSM and incident management, so I built this project around the questions I used to be asked in real service review meetings.

![Dashboard overview](images/dashboard_overview.png)

---

## Business problem

The service desk handles about 500 incidents a month across six support teams. Leadership wants to know:

1. Are we meeting our SLA targets, especially for critical (P1) incidents?
2. Which teams and categories are driving SLA breaches?
3. Which issues keep coming back, and should be investigated as problems?
4. When is demand highest, so we can plan staffing?
5. Does missing an SLA actually affect customer satisfaction?

## Tools

| Step | Tool |
|---|---|
| Data storage, cleaning, analysis | **SQL Server (T-SQL)**: CTEs, window functions, CASE logic, views |
| Data modeling and dashboard | **Power BI**: star schema with date table, DAX measures, conditional formatting |
| Dataset | Synthetic data modeled on real ServiceNow incident fields (6,007 rows, 2025) |

## Project structure

```
itsm-incident-sla-analysis/
├── data/
│   ├── incidents.csv             # raw incident data (includes data quality issues)
│   └── sla_targets.csv           # SLA hours by priority
├── sql/
│   ├── 01_create_tables.sql      # staging, dimension and fact tables
│   ├── 02_load_data.sql          # BULK INSERT from CSV
│   ├── 03_data_quality_checks.sql# profiling before cleaning
│   ├── 04_clean_transform.sql    # dedupe, trim, standardize, calculate SLA
│   ├── 05_analysis_queries.sql   # 9 business questions
│   └── 06_powerbi_view.sql       # view that feeds the dashboard
├── powerbi/
│   ├── BUILD_GUIDE.md            # page-by-page dashboard design
│   └── dax_measures.md           # all DAX measures
└── images/                       # dashboard screenshots
```

## Process

**1. Data quality checks** (`03_data_quality_checks.sql`)
Before trusting the data, I profiled it and found:
- 7 duplicate incident records
- Inconsistent text values (for example `EMAIL` vs `Email`)
- 8 subcategories with extra spaces
- 51 incidents with no resolution date, all confirmed as still open (expected, not an error)

**2. Cleaning and transformation** (`04_clean_transform.sql`)
- Removed duplicates with `ROW_NUMBER()`
- Trimmed and standardized text fields
- Calculated `resolution_hours` and an `sla_met` flag by joining to the SLA target table
- Result: 6,000 clean, unique incidents

**3. Analysis** (`05_analysis_queries.sql`)
Nine queries answer the business questions, using aggregations, CTEs, subqueries and `RANK()` window functions.

**4. Dashboard** (Power BI)
Three pages: **Executive Overview**, **Team Performance**, and **Root Cause & Demand**. See `powerbi/BUILD_GUIDE.md`.

## Key insights

| # | Finding | Recommendation |
|---|---|---|
| 1 | Overall SLA compliance is **79.0%**, below the 90% target | Focus on the two lowest-performing teams first (see #3) |
| 2 | **P1 (Critical) incidents have the worst compliance at 66.7%**; P4 (Low) is best at 86.4% | Review the P1 escalation process; the most urgent tickets should be the most reliable |
| 3 | **Claims App Support (63.4%)** and **Network Ops (63.6%)** breach SLA far more than other teams; Service Desk L1 is at 95.4% | Check staffing and handoffs for these two teams; consider runbooks so L1 can resolve more first-time |
| 4 | **August volume jumped to 665 incidents (+34% vs July)** and SLA compliance dropped to **67.2%** | Investigate what changed in August (release, migration); plan extra coverage for future changes |
| 5 | **Mondays average 25.9 incidents/day**, about 37% more than other weekdays | Shift more analyst coverage to Monday mornings |
| 6 | **VPN (12.5%)**, **Slow Performance on the Claims System (12.1%)** and **Outlook (11.0%)** are reopened about twice as often as average | Raise these as problem records for root cause analysis instead of repeatedly fixing symptoms |
| 7 | Customers rate breached incidents **3.85/5** vs **4.42/5** when SLA is met | SLA performance directly affects satisfaction, which supports the case for the actions above |

## Skills demonstrated

- **SQL:** staging-to-fact pipeline, data quality profiling, CTEs, `ROW_NUMBER()` and `RANK()` window functions, `CASE` logic, joins, views
- **Power BI:** data modeling with a date table, DAX (time intelligence, `CALCULATE`, `DIVIDE`, `SWITCH`), KPI cards, conditional formatting, slicers
- **Business analysis:** translating ITSM operations (SLAs, priorities, reopen rates, CSAT) into clear recommendations

## How to run it

1. Clone this repo.
2. In SQL Server, run the scripts in `sql/` in order (update the file path in `02_load_data.sql`).
3. Open Power BI Desktop and follow `powerbi/BUILD_GUIDE.md`.

---

*The dataset is synthetic, created for this portfolio project. It is modeled on real ITSM incident fields but contains no real company or customer data.*

**Author:** Preethi Thulasiraman · [LinkedIn](https://www.linkedin.com/in/YOUR-LINKEDIN)
