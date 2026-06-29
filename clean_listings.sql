-- ============================================================
-- clean_listings.sql
-- Moves data from listings_raw -> listings_clean, applying rules:
--   - price = 0 is invalid data -> excluded (logged as rejected)
--   - missing last_review / reviews_per_month means "no reviews yet",
--     not bad data -> last_review stays NULL, reviews_per_month -> 0
--   - missing name / host_name -> kept, just NULL
-- ============================================================

USE airbnb_analysis;

-- Clear out clean table so this can be re-run safely
TRUNCATE TABLE listings_clean;

INSERT INTO listings_clean (
    id, name, host_id, host_name, neighbourhood_group, neighbourhood,
    latitude, longitude, room_type, price, minimum_nights, number_of_reviews,
    last_review, reviews_per_month, calculated_host_listings_count, availability_365
)
SELECT
    id,
    name,
    host_id,
    host_name,
    neighbourhood_group,
    neighbourhood,
    latitude,
    longitude,
    room_type,
    price,
    minimum_nights,
    number_of_reviews,
    last_review,                                   -- NULL is fine: means never reviewed
    COALESCE(reviews_per_month, 0),                 -- no reviews yet -> 0, not missing
    calculated_host_listings_count,
    availability_365
FROM listings_raw
WHERE price > 0                                     -- exclude the $0 listings, they're bad data
  AND id IS NOT NULL;

-- Log how many rows were rejected (price = 0 or null id)
SET @rejected = (SELECT COUNT(*) FROM listings_raw WHERE price = 0 OR id IS NULL);
SET @processed = (SELECT COUNT(*) FROM listings_clean);

INSERT INTO pipeline_runs (run_type, finished_at, rows_processed, rows_rejected, status, notes)
VALUES ('clean', NOW(), @processed, @rejected, 'success',
        'Cleaned listings_raw into listings_clean; excluded price=0 rows');

SELECT @processed AS rows_cleaned, @rejected AS rows_rejected;
