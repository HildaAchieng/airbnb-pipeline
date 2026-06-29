#!/bin/bash
# ============================================================
# import_listings.sh
# Loads the raw Airbnb CSV into the listings_raw staging table.
# Designed to be run manually or via cron.
# ============================================================

set -euo pipefail

# ---- Config ----
DB_NAME="airbnb_analysis"
DB_USER="airbnb_app"
DB_PASS="changeme"        # TODO: move to a .my.cnf or env var, never hardcode in production
CSV_FILE="$(dirname "$0")/../data/listings_incoming.csv"
LOG_FILE="$(dirname "$0")/../logs/import_$(date +%Y%m%d_%H%M%S).log"

echo "=== Import started: $(date) ===" | tee -a "$LOG_FILE"

# ---- Sanity check: does the file exist? ----
if [ ! -f "$CSV_FILE" ]; then
    echo "ERROR: CSV file not found at $CSV_FILE" | tee -a "$LOG_FILE"
    mysql -u "$DB_USER" -p"$DB_PASS" "$DB_NAME" -e \
        "INSERT INTO pipeline_runs (run_type, finished_at, status, notes)
         VALUES ('import', NOW(), 'failed', 'CSV file not found');"
    exit 1
fi

ROW_COUNT_BEFORE=$(mysql -u "$DB_USER" -p"$DB_PASS" "$DB_NAME" -N -e \
    "SELECT COUNT(*) FROM listings_raw;")

# ---- Truncate raw table so re-running the script doesn't duplicate data ----
mysql -u "$DB_USER" -p"$DB_PASS" "$DB_NAME" -e "TRUNCATE TABLE listings_raw;"

# ---- Load the CSV ----
mysql --local-infile=1 -u "$DB_USER" -p"$DB_PASS" "$DB_NAME" -e "
LOAD DATA LOCAL INFILE '$CSV_FILE'
INTO TABLE listings_raw
FIELDS TERMINATED BY ','
ENCLOSED BY '\"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(id, name, host_id, host_name, neighbourhood_group, neighbourhood,
 latitude, longitude, room_type, price, minimum_nights, number_of_reviews,
 @last_review, reviews_per_month, calculated_host_listings_count, availability_365)
SET last_review = NULLIF(@last_review, '');
" 2>> "$LOG_FILE"

ROW_COUNT_AFTER=$(mysql -u "$DB_USER" -p"$DB_PASS" "$DB_NAME" -N -e \
    "SELECT COUNT(*) FROM listings_raw;")

echo "Rows imported: $ROW_COUNT_AFTER" | tee -a "$LOG_FILE"

# ---- Log the run ----
mysql -u "$DB_USER" -p"$DB_PASS" "$DB_NAME" -e "
INSERT INTO pipeline_runs (run_type, finished_at, rows_processed, status, notes)
VALUES ('import', NOW(), $ROW_COUNT_AFTER, 'success', 'Imported from listings_incoming.csv');
"

echo "=== Import finished: $(date) ===" | tee -a "$LOG_FILE"
