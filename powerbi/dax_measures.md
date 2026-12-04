# DAX Measures

All measures live in a dedicated `_Measures` table in the Power BI model.
The main table is `vw_incidents_powerbi` (the SQL view from `06_powerbi_view.sql`).

## Date table

Create it with **Modeling > New table**, then mark it as a date table
(**Table tools > Mark as date table**) and create a relationship:
`'Date'[Date]` (one) → `vw_incidents_powerbi[opened_date]` (many).

```dax
Date =
ADDCOLUMNS (
    CALENDAR ( DATE ( 2025, 1, 1 ), DATE ( 2025, 12, 31 ) ),
    "Year", YEAR ( [Date] ),
    "Month Number", MONTH ( [Date] ),
    "Month", FORMAT ( [Date], "MMM" ),
    "Day of Week", FORMAT ( [Date], "ddd" ),
    "Weekday Number", WEEKDAY ( [Date], 2 )
)
```

Sort `Month` by `Month Number`, and `Day of Week` by `Weekday Number`.

## Core KPIs

```dax
Total Incidents =
COUNTROWS ( vw_incidents_powerbi )

Open Incidents =
CALCULATE ( [Total Incidents], vw_incidents_powerbi[status] = "Open" )

Resolved Incidents =
CALCULATE ( [Total Incidents], NOT ISBLANK ( vw_incidents_powerbi[sla_met] ) )

SLA Breaches =
CALCULATE ( [Total Incidents], vw_incidents_powerbi[sla_met] = 0 )

SLA Compliance % =
DIVIDE (
    CALCULATE ( [Total Incidents], vw_incidents_powerbi[sla_met] = 1 ),
    [Resolved Incidents]
)

Avg Resolution Hours =
AVERAGE ( vw_incidents_powerbi[resolution_hours] )

Reopen Rate % =
DIVIDE ( SUM ( vw_incidents_powerbi[is_reopened] ), [Total Incidents] )

Avg CSAT =
AVERAGE ( vw_incidents_powerbi[csat_score] )
```

## Target and trend measures

```dax
SLA Target % = 0.90

SLA Gap to Target =
[SLA Compliance %] - [SLA Target %]

Incidents Prior Month =
CALCULATE ( [Total Incidents], DATEADD ( 'Date'[Date], -1, MONTH ) )

Incidents MoM % =
DIVIDE ( [Total Incidents] - [Incidents Prior Month], [Incidents Prior Month] )

Avg Incidents per Day =
DIVIDE ( [Total Incidents], DISTINCTCOUNT ( vw_incidents_powerbi[opened_date] ) )
```

## Conditional formatting

Use this in **Format > Conditional formatting > Field value** on cards and tables.

```dax
SLA Color =
SWITCH (
    TRUE (),
    [SLA Compliance %] >= 0.90, "#2E7D32",   -- green: meets target
    [SLA Compliance %] >= 0.80, "#F9A825",   -- amber: at risk
    "#C62828"                                -- red: below 80%
)
```
