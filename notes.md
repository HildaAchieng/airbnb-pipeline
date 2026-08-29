# Airbnb Data Pipeline Notes

## Overview
This document logs key operations, schema choices, and maintenance notes for the NYC Airbnb automated data pipeline.

## Pipeline Steps
1. **Raw Data Ingestion:** Loads `listings_incoming.csv` into `listings_raw`.
2. **Data Cleaning:** Cleans price formats, filters invalid rows (`price = 0`), and populates `listings_clean`.
3. **Execution Logging:** Records run timestamp, processed row count, and status into `pipeline_runs`.

## Cron Schedule
- Runs daily at 02:00 AM via system `crontab`.
