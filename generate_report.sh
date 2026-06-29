#!/bin/bash
# ============================================================
# generate_report.sh
# Queries listings_clean and writes a readable market summary
# to /reports, timestamped. Meant to run nightly via cron.
# ============================================================

set -euo pipefail

DB_NAME="airbnb_analysis"
DB_USER="airbnb_app"
DB_PASS="changeme"        # TODO: move to .my.cnf or env var
REPORT_DIR="$(dirname "$0")/../reports"
REPORT_FILE="$REPORT_DIR/report_$(date +%Y%m%d_%H%M%S).txt"
LOG_FILE="$(dirname "$0")/../logs/report_$(date +%Y%m%d_%H%M%S).log"

mysql_query() {
    mysql -u "$DB_USER" -p"$DB_PASS" "$DB_NAME" -t -e "$1"
}

{
    echo "============================================================"
    echo " NYC AIRBNB MARKET REPORT"
    echo " Generated: $(date)"
    echo "============================================================"
    echo

    echo "--- Overview ---"
    mysql_query "
        SELECT
            COUNT(*) AS total_listings,
            ROUND(AVG(price), 2) AS avg_price,
            ROUND(AVG(availability_365), 0) AS avg_days_available_per_year
        FROM listings_clean;
    "
    echo

    echo "--- Top 5 Neighbourhoods by Average Price ---"
    mysql_query "
        SELECT neighbourhood, neighbourhood_group,
               COUNT(*) AS listing_count,
               ROUND(AVG(price), 2) AS avg_price
        FROM listings_clean
        GROUP BY neighbourhood, neighbourhood_group
        HAVING listing_count >= 10
        ORDER BY avg_price DESC
        LIMIT 5;
    "
    echo

    echo "--- Listings by Room Type ---"
    mysql_query "
        SELECT room_type,
               COUNT(*) AS total,
               ROUND(AVG(price), 2) AS avg_price
        FROM listings_clean
        GROUP BY room_type
        ORDER BY total DESC;
    "
    echo

    echo "--- Borough Summary ---"
    mysql_query "
        SELECT neighbourhood_group AS borough,
               COUNT(*) AS total_listings,
               ROUND(AVG(price), 2) AS avg_price,
               ROUND(AVG(number_of_reviews), 1) AS avg_reviews
        FROM listings_clean
        GROUP BY neighbourhood_group
        ORDER BY total_listings DESC;
    "
    echo

    echo "--- Most Active Hosts (by listing count) ---"
    mysql_query "
        SELECT host_name,
               calculated_host_listings_count AS listings_owned
        FROM listings_clean
        GROUP BY host_id, host_name, calculated_host_listings_count
        ORDER BY listings_owned DESC
        LIMIT 5;
    "

} | tee "$REPORT_FILE" >> "$LOG_FILE"

echo "Report written to $REPORT_FILE"

# Log the run
mysql -u "$DB_USER" -p"$DB_PASS" "$DB_NAME" -e "
INSERT INTO pipeline_runs (run_type, finished_at, status, notes)
VALUES ('report', NOW(), 'success', 'Report saved to $(basename "$REPORT_FILE")');
"
