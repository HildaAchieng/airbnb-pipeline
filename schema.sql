-- ============================================================
-- Airbnb Market Analysis Pipeline — Database Schema
-- Dataset: NYC Airbnb Open Data (Kaggle)
-- Author: Hilda
-- ============================================================

CREATE DATABASE IF NOT EXISTS airbnb_analysis;
USE airbnb_analysis;

-- Raw staging table: mirrors the CSV exactly, no constraints.
-- Everything lands here first so a messy import never breaks the pipeline.
DROP TABLE IF EXISTS listings_raw;
CREATE TABLE listings_raw (
    id                              BIGINT,
    name                            TEXT,
    host_id                         BIGINT,
    host_name                       VARCHAR(255),
    neighbourhood_group             VARCHAR(100),
    neighbourhood                   VARCHAR(100),
    latitude                        DECIMAL(10,6),
    longitude                       DECIMAL(10,6),
    room_type                       VARCHAR(50),
    price                           DECIMAL(10,2),
    minimum_nights                  INT,
    number_of_reviews               INT,
    last_review                     DATE,
    reviews_per_month               DECIMAL(6,2),
    calculated_host_listings_count  INT,
    availability_365                INT
);

-- Clean table: this is what reports query against.
-- Built by the cleaning script — bad rows, duplicates, and nulls handled here.
DROP TABLE IF EXISTS listings_clean;
CREATE TABLE listings_clean (
    id                              BIGINT PRIMARY KEY,
    name                            VARCHAR(500),
    host_id                         BIGINT,
    host_name                       VARCHAR(255),
    neighbourhood_group             VARCHAR(100),
    neighbourhood                   VARCHAR(100),
    latitude                        DECIMAL(10,6),
    longitude                       DECIMAL(10,6),
    room_type                       VARCHAR(50),
    price                           DECIMAL(10,2),
    minimum_nights                  INT,
    number_of_reviews               INT,
    last_review                     DATE NULL,
    reviews_per_month               DECIMAL(6,2) DEFAULT 0,
    calculated_host_listings_count  INT,
    availability_365                INT,
    imported_at                     TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    INDEX idx_neighbourhood (neighbourhood),
    INDEX idx_room_type (room_type),
    INDEX idx_price (price)
);

-- Log table: tracks every pipeline run for accountability/debugging.
-- This is what you point to in an interview to show you thought about ops, not just queries.
DROP TABLE IF EXISTS pipeline_runs;
CREATE TABLE pipeline_runs (
    run_id          INT AUTO_INCREMENT PRIMARY KEY,
    run_type        VARCHAR(50),       -- 'import', 'clean', 'report'
    started_at      TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    finished_at     TIMESTAMP NULL,
    rows_processed  INT,
    rows_rejected   INT,
    status          VARCHAR(20),       -- 'success', 'failed'
    notes           TEXT
);
