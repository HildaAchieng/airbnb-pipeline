# NYC Airbnb Market Analysis Pipeline

An automated data pipeline that imports raw Airbnb listing data into MySQL,
cleans it, and generates market analysis reports — built end-to-end on
Linux with bash scripting and cron automation.

## Why this project

Most data analysis tutorials stop at "run a query in a notebook." This
project instead builds the *operational* side: getting data automatically
ingested, cleaned, and reported on a schedule, the way a real pipeline
would run in production — without needing a paid cloud service.

## Stack

- **MySQL** — schema design, staging vs. clean table pattern, indexing
- **Bash** — import and reporting scripts, error handling
- **Cron** — scheduled, unattended execution
- **Linux (Ubuntu)** — the whole pipeline runs as a set of shell + SQL jobs

## Dataset

[NYC Airbnb Open Data](https://www.kaggle.com/datasets/dgomonov/new-york-city-airbnb-open-data)
(Kaggle) — ~48,900 real Airbnb listings across NYC's five boroughs, including
price, room type, host info, reviews, and availability.

## Architecture

```
data/listings_incoming.csv
        │
        ▼
 import_listings.sh  ──────►  listings_raw   (staging — exact CSV mirror)
        │
        ▼
 clean_listings.sql  ──────►  listings_clean (deduped, validated, typed)
        │
        ▼
 generate_report.sh  ──────►  reports/report_<timestamp>.txt
```

Every run is logged to a `pipeline_runs` table, so the system tracks its
own history — rows processed, rows rejected, success/failure, timestamps.

## Data cleaning decisions

Real data is messy, and the cleaning rules here are intentional rather than
just "drop anything with a blank cell":

- **`price = 0`** → excluded. An Airbnb listing can't legitimately cost $0;
  this is bad data, not a missing value. (11 rows in this dataset.)
- **`last_review` / `reviews_per_month` missing** → kept, not dropped.
  A listing with no reviews yet is valid; it's just new or rarely booked.
  `last_review` stays `NULL`, `reviews_per_month` defaults to `0`.
- **Missing `name` / `host_name`** → kept, field set to `NULL`. Doesn't
  affect price/location analysis, no reason to lose the row.

## Setup

1. Create the database and tables:
   ```
   mysql -u root -p < sql/schema.sql
   ```
2. Create a dedicated app user (don't run pipelines as root):
   ```sql
   CREATE USER 'airbnb_app'@'localhost' IDENTIFIED BY 'changeme';
   GRANT ALL PRIVILEGES ON airbnb_analysis.* TO 'airbnb_app'@'localhost';
   ```
3. Place the dataset CSV at `data/listings_incoming.csv`
4. Run the pipeline manually once to confirm it works:
   ```
   ./scripts/import_listings.sh
   mysql -u airbnb_app -p airbnb_analysis < sql/clean_listings.sql
   ./scripts/generate_report.sh
   ```
5. Automate it — see `scripts/crontab_setup.txt` for the cron entries.

## Sample report output

```
--- Overview ---
total_listings: 48884
avg_price: 152.76
avg_days_available_per_year: 113

--- Top 5 Neighbourhoods by Average Price ---
Tribeca (Manhattan): 177 listings, avg $490.64
Riverdale (Bronx): 11 listings, avg $442.09
Battery Park City (Manhattan): 70 listings, avg $367.56

--- Borough Summary ---
Manhattan: 21660 listings, avg $196.88
Brooklyn: 20095 listings, avg $124.44
Queens: 5666 listings, avg $99.52
```

## What this demonstrates

- Designing a schema with a staging/clean table separation (a real-world
  pattern, not just "one big table")
- Writing idempotent scripts — safe to re-run without duplicating data
- Defensible data cleaning decisions, not blind `DROP NULL`
- Operational logging — every pipeline run is tracked, not just the data
- Scheduling unattended jobs with cron
- Practical bash: `set -euo pipefail`, error handling, logging to file

## Possible extensions

- Swap the CSV source for a live API (would change "import" into a true
  daily-refresh pipeline)
- Add email/Slack alerting on pipeline failure
- Build a small dashboard (Power BI / Python) on top of `listings_clean`
