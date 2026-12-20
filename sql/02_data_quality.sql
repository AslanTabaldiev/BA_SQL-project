-- =====================================================================
-- 02_data_quality.sql
-- Part 1. Data checks: size, missing values, duplicates, broken keys,
--         strange values.
-- Part 2. Prepared tables for the analysis (like temp tables, but kept),
--         so the business queries in 03-05 stay short.
-- =====================================================================


-- =====================================================================
-- PART 1. DATA CHECKS
-- =====================================================================

-- 1.1 Size and time range of the purchases
SELECT COUNT(*)                      AS lines,
       COUNT(DISTINCT basket_id)     AS baskets,
       COUNT(DISTINCT household_key) AS households,
       MIN(day)                      AS first_day,
       MAX(day)                      AS last_day,
       MAX(week_no)                  AS last_week
FROM transaction_data;

-- 1.2 Active households per week: weeks 1-17 are a ramp-up of the
-- panel, so trends later use weeks 18-101 (week 102 has only 6 days).
SELECT week_no, COUNT(DISTINCT household_key) AS households
FROM transaction_data
WHERE week_no <= 20
GROUP BY week_no
ORDER BY week_no;


-- 1.3 Missing values: COUNT(*) - COUNT(column) = number of NULLs
SELECT COUNT(*) - COUNT(household_key) AS missing_household,
       COUNT(*) - COUNT(basket_id)     AS missing_basket,
       COUNT(*) - COUNT(product_id)    AS missing_product,
       COUNT(*) - COUNT(sales_value)   AS missing_sales,
       COUNT(*) - COUNT(day)           AS missing_day
FROM transaction_data;

-- In text columns an empty value can also be '' or ' ', so TRIM it.
SELECT SUM(CASE WHEN department IS NULL OR TRIM(department) = '' THEN 1 ELSE 0 END) AS missing_department,
       SUM(CASE WHEN commodity_desc IS NULL OR TRIM(commodity_desc) = '' THEN 1 ELSE 0 END) AS missing_commodity,
       SUM(CASE WHEN brand IS NULL OR TRIM(brand) = '' THEN 1 ELSE 0 END) AS missing_brand
FROM product;

SELECT COUNT(*) - COUNT(age_desc)    AS missing_age,
       COUNT(*) - COUNT(income_desc) AS missing_income,
       SUM(CASE WHEN kid_category_desc = 'None/Unknown' THEN 1 ELSE 0 END) AS kids_unknown
FROM hh_demographic;

-- Demographics exist only for part of the households.
SELECT (SELECT COUNT(DISTINCT household_key) FROM transaction_data) AS all_households,
       (SELECT COUNT(*) FROM hh_demographic)                        AS with_demographics;


-- 1.4 Duplicates: GROUP BY the columns that must be unique,
-- HAVING COUNT(*) > 1 shows the values that repeat.

-- One line = one product in one basket, so basket + product must be unique.
SELECT COUNT(*) AS duplicated_pairs
FROM (SELECT basket_id, product_id
      FROM transaction_data
      GROUP BY basket_id, product_id
      HAVING COUNT(*) > 1) AS d;

SELECT COUNT(*) AS duplicated_products
FROM (SELECT product_id FROM product
      GROUP BY product_id HAVING COUNT(*) > 1) AS d;

SELECT COUNT(*) AS duplicated_households
FROM (SELECT household_key FROM hh_demographic
      GROUP BY household_key HAVING COUNT(*) > 1) AS d;

SELECT COUNT(*) AS duplicated_redemptions
FROM (SELECT household_key, day, coupon_upc, campaign FROM coupon_redempt
      GROUP BY household_key, day, coupon_upc, campaign HAVING COUNT(*) > 1) AS d;

-- The coupon table HAS duplicates: how many rows repeat and how many
-- extra copies there are (copies - 1 = rows to delete).
SELECT COUNT(*)         AS repeated_rows,
       SUM(copies - 1)  AS extra_copies
FROM (SELECT coupon_upc, product_id, campaign, COUNT(*) AS copies
      FROM coupon
      GROUP BY coupon_upc, product_id, campaign
      HAVING COUNT(*) > 1) AS d;

SELECT coupon_upc, product_id, campaign, COUNT(*) AS copies
FROM coupon
GROUP BY coupon_upc, product_id, campaign
HAVING COUNT(*) > 1
ORDER BY copies DESC
LIMIT 5;


-- 1.5 Broken keys: LEFT JOIN to the parent table; if the parent row
-- is missing, its key IS NULL.
SELECT COUNT(*) AS lines_without_product
FROM transaction_data t
LEFT JOIN product p ON p.product_id = t.product_id
WHERE p.product_id IS NULL;

SELECT COUNT(*) AS redemptions_without_campaign
FROM coupon_redempt r
LEFT JOIN campaign_desc d ON d.campaign = r.campaign
WHERE d.campaign IS NULL;

SELECT COUNT(*) AS redemptions_not_targeted
FROM coupon_redempt r
LEFT JOIN campaign_table c ON c.campaign = r.campaign
                          AND c.household_key = r.household_key
WHERE c.household_key IS NULL;


-- 1.6 Strange values
SELECT SUM(CASE WHEN sales_value = 0 THEN 1 ELSE 0 END) AS zero_sales,
       SUM(CASE WHEN quantity = 0 THEN 1 ELSE 0 END)    AS zero_quantity,
       SUM(CASE WHEN sales_value < 0 THEN 1 ELSE 0 END) AS negative_sales,
       MAX(quantity)                                    AS max_quantity
FROM transaction_data;

-- Huge quantities are fuel, where quantity is not "items",
-- so the analysis uses money (sales_value), not quantity.
SELECT p.department, MAX(t.quantity) AS max_quantity
FROM transaction_data t
JOIN product p ON p.product_id = t.product_id
GROUP BY p.department
ORDER BY max_quantity DESC
LIMIT 3;


-- =====================================================================
-- PART 2. PREPARED TABLES (used by 03, 04, 05)
-- =====================================================================
DROP TABLE IF EXISTS sales, baskets, households, campaign_households, coupon_clean;

-- sales: real sales lines only (no zero sales or zero quantity),
-- with the product department and category.
CREATE TABLE sales AS
SELECT t.household_key,
       t.basket_id,
       t.day,
       t.week_no,
       t.sales_value,
       t.retail_disc,
       t.coupon_disc,
       t.coupon_match_disc,
       p.department,
       p.commodity_desc
FROM transaction_data t
JOIN product p ON p.product_id = t.product_id
WHERE t.sales_value > 0
  AND t.quantity > 0;

-- baskets: one row per basket (receipt).
-- Discounts are negative in the data, so "-" makes them positive.
CREATE TABLE baskets AS
SELECT basket_id,
       household_key,
       MIN(day)                                AS day,
       MIN(week_no)                            AS week_no,
       SUM(sales_value)                        AS basket_value,
       -SUM(retail_disc + coupon_disc + coupon_match_disc) AS discount
FROM sales
GROUP BY basket_id, household_key;

-- households: one row per household with its totals,
-- campaign flags (1 = yes, 0 = no) and demographics.
CREATE TABLE households AS
SELECT b.household_key,
       SUM(b.basket_value)                     AS revenue,
       COUNT(*)                                AS baskets,
       COUNT(DISTINCT b.day)                   AS shop_days,
       MIN(b.day)                              AS first_day,
       MAX(b.day)                              AS last_day,
       MAX(b.week_no) - MIN(b.week_no) + 1     AS active_weeks,
       CASE WHEN b.household_key IN (SELECT household_key FROM campaign_table)
            THEN 1 ELSE 0 END                  AS targeted,
       CASE WHEN b.household_key IN (SELECT household_key FROM coupon_redempt)
            THEN 1 ELSE 0 END                  AS redeemed,
       COALESCE(d.income_desc, 'No data')      AS income_desc,
       COALESCE(d.hh_comp_desc, 'No data')     AS hh_comp_desc
FROM baskets b
LEFT JOIN hh_demographic d ON d.household_key = b.household_key
GROUP BY b.household_key, d.income_desc, d.hh_comp_desc;

-- campaign_households: one row per "household received a campaign",
-- redeemed = 1 if the household used at least one coupon of it.
-- before_start_day: start of a period of the same length right before
-- the campaign (to compare spend "before" vs "during").
CREATE TABLE campaign_households AS
SELECT c.campaign,
       d.description                           AS campaign_type,
       d.start_day,
       d.end_day,
       d.start_day - (d.end_day - d.start_day + 1) AS before_start_day,
       c.household_key,
       CASE WHEN r.household_key IS NULL THEN 0 ELSE 1 END AS redeemed
FROM campaign_table c
JOIN campaign_desc d ON d.campaign = c.campaign
LEFT JOIN (SELECT DISTINCT campaign, household_key FROM coupon_redempt) r
       ON r.campaign = c.campaign
      AND r.household_key = c.household_key;

-- coupon_clean: the coupon table without duplicate rows.
CREATE TABLE coupon_clean AS
SELECT DISTINCT coupon_upc, product_id, campaign
FROM coupon;

-- What the cleaning removed
SELECT (SELECT COUNT(*) FROM transaction_data) AS raw_lines,
       (SELECT COUNT(*) FROM sales)            AS clean_lines,
       (SELECT COUNT(*) FROM coupon)           AS raw_coupons,
       (SELECT COUNT(*) FROM coupon_clean)     AS clean_coupons,
       (SELECT COUNT(*) FROM households)       AS households,
       (SELECT COUNT(*) FROM campaign_households) AS household_campaigns;
