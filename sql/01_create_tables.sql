-- =====================================================================
-- 01_create_tables.sql
-- Creates the tables of the Dunnhumby "The Complete Journey" dataset.
-- Run inside the database loyalty_journey.
--
-- No primary keys on purpose: the raw CSV files are loaded as they are,
-- and duplicates / broken keys are checked in 02_data_quality.sql.
-- Keys are added only after the checks pass (see the end of 02).
-- =====================================================================

DROP TABLE IF EXISTS transaction_data, product, hh_demographic,
                     campaign_desc, campaign_table, coupon,
                     coupon_redempt, causal_data CASCADE;

-- One household = one loyalty card. Demographics exist only for part of them.
CREATE TABLE hh_demographic (
    age_desc            TEXT,
    marital_status_code TEXT,      -- A = married, B = single, U = unknown
    income_desc         TEXT,
    homeowner_desc      TEXT,
    hh_comp_desc        TEXT,
    household_size_desc TEXT,
    kid_category_desc   TEXT,
    household_key       INTEGER
);

-- Product catalogue.
CREATE TABLE product (
    product_id           BIGINT,
    manufacturer         INTEGER,
    department           TEXT,
    brand                TEXT,     -- National / Private
    commodity_desc       TEXT,
    sub_commodity_desc   TEXT,
    curr_size_of_product TEXT
);

-- One row = one product line in one basket (receipt).
CREATE TABLE transaction_data (
    household_key     INTEGER,
    basket_id         BIGINT,
    day               INTEGER,        -- day number 1..711, not a date
    product_id        BIGINT,
    quantity          INTEGER,
    sales_value       NUMERIC(10,2),  -- money the retailer receives
    store_id          INTEGER,
    retail_disc       NUMERIC(10,2),  -- loyalty card discount (negative)
    trans_time        INTEGER,        -- HHMM, e.g. 1631 = 16:31
    week_no           INTEGER,        -- week number 1..102
    coupon_disc       NUMERIC(10,2),  -- manufacturer coupon discount (negative)
    coupon_match_disc NUMERIC(10,2)   -- retailer's match of the coupon (negative)
);

-- 30 marketing campaigns of three types (TypeA / TypeB / TypeC).
CREATE TABLE campaign_desc (
    description TEXT,
    campaign    INTEGER,
    start_day   INTEGER,
    end_day     INTEGER
);

-- Which household received which campaign.
CREATE TABLE campaign_table (
    description   TEXT,
    household_key INTEGER,
    campaign      INTEGER
);

-- Which coupon (UPC) is valid for which product in which campaign.
CREATE TABLE coupon (
    coupon_upc BIGINT,
    product_id BIGINT,
    campaign   INTEGER
);

-- Which household redeemed which coupon and when.
CREATE TABLE coupon_redempt (
    household_key INTEGER,
    day           INTEGER,
    coupon_upc    BIGINT,
    campaign      INTEGER
);

-- Store displays and mailers per product/week (optional, ~37M rows, not used
-- in the analysis).
CREATE TABLE causal_data (
    product_id BIGINT,
    store_id   INTEGER,
    week_no    INTEGER,
    display    TEXT,
    mailer     TEXT
);
