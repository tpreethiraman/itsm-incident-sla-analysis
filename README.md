# IT Incident Management: What Really Causes SLA Misses?

An end-to-end analysis of **24,918 real ServiceNow incidents** using **MySQL** and **Power BI**. The goal: find out why incidents miss their SLA and what a service desk manager should fix first.

> **Key finding:** Incidents that stay with one team meet SLA **78.4%** of the time. Incidents reassigned 3 or more times meet SLA only **25.0%** of the time and take about **4.5x longer** to resolve.

![IT Service Desk SLA Performance dashboard](images/dashboard-page1.png)

---

## Why this project

I spent 5+ years working in IT service management and incident management. Every day I saw tickets bounce between support teams, and I wanted to measure what that actually costs. This project combines that hands-on ITSM experience with SQL and Power BI to turn an incident log into clear, actionable insight.

---

## Business questions

1. **Volume:** How many incidents are opened, and through which channels and categories?
2. **SLA:** What share of incidents meet SLA, overall and by priority?
3. **Drivers:** How does SLA performance change as reassignments increase?
4. **Speed:** How long does it take to resolve incidents?
5. **Recommendation:** What should the service desk fix first?

---

## Dataset

- **Source:** [Incident management process enriched event log](https://archive.ics.uci.edu/dataset/498/incident+management+process+enriched+event+log), UCI Machine Learning Repository
- **Origin:** an anonymized event log from the audit system of a ServiceNow instance used by an IT company
- **Size:** 141,712 rows (events) and 36 columns, covering 24,918 incidents
- **Period:** incidents opened between February 2016 and February 2017
- **License:** CC BY 4.0
- **Citation:** Amaral, C. A. L., Fantinato, M., & Peres, S. M. (2019). *Incident management process enriched event log*. UCI Machine Learning Repository.

**Important:** the data is an *event log*. Each row is one update to an incident, so one incident appears many times. Turning it into one row per incident was the first major task. The raw CSV is not stored in this repo; download it from the link above.

---

## Tools

| Tool | Used for |
| --- | --- |
| MySQL 8.0 / MySQL Workbench | Importing, cleaning and exploring the data |
| Power BI Desktop | Data model, DAX measures and the dashboard |
| GitHub | Sharing the code and results |

---

## Data preparation (SQL)

All steps are in [`sql/cleaning_and_analysis.sql`](sql/cleaning_and_analysis.sql).

1. **Explored the raw file first.** Found that missing values are stored as `?`, dates are day-first (`6/3/2016 10:00`), and `sys_mod_count` sometimes skips numbers, so not every update was logged.
2. **Imported the raw data** into a text-only staging table with `LOAD DATA LOCAL INFILE`, then verified 141,712 rows and 24,918 unique incidents, with no hidden line-ending characters.
3. **Kept one row per incident.** Used the window function `ROW_NUMBER() OVER (PARTITION BY number ORDER BY sys_mod_count DESC)` to keep only the latest update of each incident, giving exactly 24,918 rows.
4. **Cleaned the columns:** turned `?` into `NULL`, converted text to numbers and dates (`STR_TO_DATE` with a day-first format), and turned `true`/`false` into 1/0.
5. **Created new fields:**
   - `resolution_hours`: hours from opened to resolved
   - `reassign_band`: 0, 1, 2 or 3+ reassignments
6. **Checked data quality:** no negative resolution times; all reassignment groups add up to 24,918.

### Handling missing resolved dates

**1,556 incidents (6.2%)** were closed but never marked as resolved. From my experience in incident management, agents sometimes close a ticket directly instead of resolving it first.

**Decision:** I kept these incidents in all counts and SLA rates, but excluded them from resolution-time calculations. Using the close date instead would make resolution times look longer than they were, because tickets are often closed automatically days after being resolved.

---

## Power BI

- **Data model:** `incidents_clean` fact table connected to a DAX **Date** table (marked as the date table) in a one-to-many relationship.
- **DAX measures:** Total Incidents, SLA Met %, Reassigned %, Median Resolution Hours, and a `Bar Color` measure that highlights the 3+ reassignment bar with conditional formatting.
- **Checks:** every measure was compared with the same calculation in SQL before building visuals.
- **Interactivity:** priority buttons filter the whole page.

The report file is [`powerbi/itsm.pbix`](powerbi/itsm.pbix).

---

## Key findings

| KPI | Value |
| --- | ---: |
| Total incidents | 24,918 |
| SLA met | 63.4% |
| Reassigned at least once | 45.6% |
| Median hours to resolve | 22.1 |

### 1. Reassignments are strongly linked to SLA misses

| Reassignments | Incidents | SLA met | Avg hours to resolve |
| --- | ---: | ---: | ---: |
| 0 | 13,549 | 78.4% | 95.0 |
| 1 | 6,238 | 57.1% | 173.3 |
| 2 | 2,283 | 39.9% | 315.6 |
| 3+ | 2,848 | 25.0% | 429.2 |

Each extra reassignment lowers the SLA met rate by roughly 15–20 percentage points. The median resolution time (22.1 hours) is far below the averages, which shows a long tail of incidents that stay open for weeks.

### 2. The pattern holds within the same priority

To check whether reassigned tickets were simply higher priority, I compared incidents within each priority level:

| Priority | 0 reassignments | 3+ reassignments |
| --- | ---: | ---: |
| 3 - Moderate (94% of incidents) | 79.6% | 24.8% |
| 4 - Low | 89.0% | 64.5% |

The drop remains even when comparing like with like, which makes the finding stronger.

### 3. Critical and High incidents almost never meet SLA

| Priority | Incidents | SLA met |
| --- | ---: | ---: |
| 1 - Critical | 270 | 0–3.6% |
| 2 - High | 408 | 0–0.8% |

Even with zero reassignments, very few Critical or High incidents met SLA. Possible reasons include very tight targets, priorities raised after the SLA clock started, or how SLA was recorded. **This needs to be confirmed with the service desk before drawing conclusions.** These groups are also small, so their percentages are less reliable.

---

## Recommendations

1. **Improve first-time routing.** Review categories and assignment rules for the incidents most often reassigned, so tickets reach the right team the first time.
2. **Track reassignment as a KPI.** Add "reassignment rate" to service desk reporting alongside SLA met %.
3. **Investigate Critical and High SLA targets** with the service desk to find out whether the targets, the priority process or the data is the problem.

---

## Limitations

- The dataset does not include the SLA targets themselves, only whether each incident met its SLA. SLA targets in ServiceNow are usually set by priority.
- The analysis shows a strong **link** between reassignment and SLA misses, not proof that reassignment **causes** them.
- The data comes from a single company and covers 2016–2017. ITSM processes work the same way today, but the exact numbers may differ elsewhere.
- Some updates are missing from the event log (gaps in `sys_mod_count`).

---

## Repository structure

```
itsm-incident-sla-analysis/
├── README.md
├── sql/
│   └── cleaning_and_analysis.sql
├── powerbi/
│   └── itsm.pbix
└── images/
    └── dashboard-page1.png
```

---

## How to reproduce

1. Download the dataset from the UCI link above.
2. In MySQL 8.0+, run `sql/cleaning_and_analysis.sql`. Update the file path in the `LOAD DATA LOCAL INFILE` statement to point to your copy of `incident_event_log.csv`.
3. Open `powerbi/itsm.pbix` in Power BI Desktop and point the MySQL data source to your own database.

---

## About me

**Preethi Thulasiraman**, BI / Power BI analyst based in Dallas–Fort Worth, TX, with 5+ years of experience in ITSM, incident management and the insurance domain. Microsoft Certified: Power BI Data Analyst Associate (PL-300).

- LinkedIn: [preethi-thulasiraman](https://www.linkedin.com/in/preethi-thulasiraman/)
- GitHub: [tpreethiraman](https://github.com/tpreethiraman)
