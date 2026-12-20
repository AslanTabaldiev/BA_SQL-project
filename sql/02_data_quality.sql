-- =====================================================================
-- 02_data_quality.sql
-- Data checks before the analysis:
--   A. row counts and time range
--   B. missing values (NULL or empty text)
--   C. duplicates
--   D. "orphan" keys (a key that does not exist in the parent table)
--   E. strange values (zero sales, positive discounts, bad time)
--   F. coverage of demographics
--   G. clean views used by all later scripts
-- =====================================================================


-- ---------------------------------------------------------------------
-- A. Row counts and time range
-- ---------------------------------------------------------------------
SELECT COUNT(*)                      AS lines,
       COUNT(DISTINCT basket_id)     AS baskets,
       COUNT(DISTINCT household_key) AS households,
       COUNT(DISTINCT store_id)      AS stores,
       MIN(day) AS first_day, MAX(day) AS last_day,
       MIN(week_no) AS first_week, MAX(week_no) AS last_week
FROM transaction_data;

-- Households per week: the first ~15 weeks are a ramp-up (the panel is
-- still being recruited), so trends are read from week 16.
SELECT week_no, COUNT(DISTINCT household_key) AS active_households
FROM transaction_data
WHERE week_no <= 20
GROUP BY week_no
ORDER BY week_no;


-- ---------------------------------------------------------------------
-- B. Missing values
-- COUNT(*) - COUNT(col) = number of NULLs in the column.
-- For text columns empty strings are counted too (NULLIF + TRIM).
-- ---------------------------------------------------------------------
SELECT 'transaction_data' AS table_name,
       COUNT(*) - COUNT(household_key) AS null_household,
       COUNT(*) - COUNT(basket_id)     AS null_basket,
       COUNT(*) - COUNT(product_id)    AS null_product,
       COUNT(*) - COUNT(sales_value)   AS null_sales,
       COUNT(*) - COUNT(day)           AS null_day,
       COUNT(*) - COUNT(store_id)      AS null_store
FROM transaction_data;

SELECT 'product' AS table_name,
       COUNT(*) - COUNT(NULLIF(TRIM(department), ''))           AS missing_department,
       COUNT(*) - COUNT(NULLIF(TRIM(brand), ''))                AS missing_brand,
       COUNT(*) - COUNT(NULLIF(TRIM(commodity_desc), ''))       AS missing_commodity,
       COUNT(*) - COUNT(NULLIF(TRIM(curr_size_of_product), '')) AS missing_size,
       COUNT(*) FILTER (WHERE commodity_desc = 'NO COMMODITY DESCRIPTION') AS no_commodity_label
FROM product;

SELECT 'hh_demographic' AS table_name,
       COUNT(*) - COUNT(NULLIF(TRIM(age_desc), ''))    AS missing_age,
       COUNT(*) - COUNT(NULLIF(TRIM(income_desc), '')) AS missing_income,
       COUNT(*) FILTER (WHERE kid_category_desc = 'None/Unknown') AS kids_unknown,
       COUNT(*) FILTER (WHERE marital_status_code = 'U')          AS marital_unknown
FROM hh_demographic;

SELECT 'coupon_redempt' AS table_name,
       COUNT(*) - COUNT(household_key) AS null_household,
       COUNT(*) - COUNT(coupon_upc)    AS null_coupon,
       COUNT(*) - COUNT(campaign)      AS null_campaign
FROM coupon_redempt;


-- ---------------------------------------------------------------------
-- C. Duplicates
-- Full-row duplicates: rows minus distinct rows.
-- ---------------------------------------------------------------------
SELECT 'transaction_data (full row)' AS check_name,
       COUNT(*) - (SELECT COUNT(*) FROM (SELECT DISTINCT * FROM transaction_data) d) AS duplicates
FROM transaction_data
UNION ALL
SELECT 'transaction_data (basket + product)',
       COUNT(*) - COUNT(DISTINCT (basket_id, product_id))
FROM transaction_data
UNION ALL
SELECT 'product (product_id)',      COUNT(*) - COUNT(DISTINCT product_id)    FROM product
UNION ALL
SELECT 'hh_demographic (household)', COUNT(*) - COUNT(DISTINCT household_key) FROM hh_demographic
UNION ALL
SELECT 'campaign_desc (campaign)',  COUNT(*) - COUNT(DISTINCT campaign)      FROM campaign_desc
UNION ALL
SELECT 'campaign_table (household + campaign)',
       COUNT(*) - COUNT(DISTINCT (household_key, campaign)) FROM campaign_table
UNION ALL
SELECT 'coupon_redempt (full row)',
       COUNT(*) - COUNT(DISTINCT (household_key, day, coupon_upc, campaign)) FROM coupon_redempt
UNION ALL
SELECT 'coupon (full row)',
       COUNT(*) - COUNT(DISTINCT (coupon_upc, product_id, campaign)) FROM coupon;

-- coupon has duplicates: show examples.
SELECT coupon_upc, product_id, campaign, COUNT(*) AS copies
FROM coupon
GROUP BY coupon_upc, product_id, campaign
HAVING COUNT(*) > 1
ORDER BY copies DESC
LIMIT 10;


-- ---------------------------------------------------------------------
-- D. Orphan keys (referential integrity)
-- ---------------------------------------------------------------------
SELECT 'transactions without product' AS check_name, COUNT(*) AS bad_rows
FROM transaction_data t
WHERE NOT EXISTS (SELECT 1 FROM product p WHERE p.product_id = t.product_id)
UNION ALL
SELECT 'demographics without transactions', COUNT(*)
FROM hh_demographic h
WHERE NOT EXISTS (SELECT 1 FROM transaction_data t WHERE t.household_key = h.household_key)
UNION ALL
SELECT 'campaign_table without campaign_desc', COUNT(*)
FROM campaign_table c
WHERE NOT EXISTS (SELECT 1 FROM campaign_desc d WHERE d.campaign = c.campaign)
UNION ALL
SELECT 'campaign_table: type differs from campaign_desc', COUNT(*)
FROM campaign_table c
JOIN campaign_desc d ON d.campaign = c.campaign
WHERE c.description <> d.description
UNION ALL
SELECT 'redemptions without campaign_desc', COUNT(*)
FROM coupon_redempt r
WHERE NOT EXISTS (SELECT 1 FROM campaign_desc d WHERE d.campaign = r.campaign)
UNION ALL
SELECT 'redemptions by a household that was not targeted', COUNT(*)
FROM coupon_redempt r
WHERE NOT EXISTS (SELECT 1 FROM campaign_table c
                  WHERE c.campaign = r.campaign AND c.household_key = r.household_key)
UNION ALL
SELECT 'redemptions of a coupon not in coupon table', COUNT(*)
FROM coupon_redempt r
WHERE NOT EXISTS (SELECT 1 FROM coupon c
                  WHERE c.campaign = r.campaign AND c.coupon_upc = r.coupon_upc)
UNION ALL
SELECT 'redemptions outside the campaign dates', COUNT(*)
FROM coupon_redempt r
JOIN campaign_desc d ON d.campaign = r.campaign
WHERE r.day NOT BETWEEN d.start_day AND d.end_day;


-- ---------------------------------------------------------------------
-- E. Strange values
-- ---------------------------------------------------------------------
SELECT COUNT(*) FILTER (WHERE sales_value = 0)                 AS zero_sales,
       COUNT(*) FILTER (WHERE quantity = 0)                    AS zero_quantity,
       COUNT(*) FILTER (WHERE sales_value < 0)                 AS negative_sales,
       COUNT(*) FILTER (WHERE retail_disc > 0)                 AS positive_card_discount,
       COUNT(*) FILTER (WHERE coupon_disc > 0)                 AS positive_coupon_discount,
       COUNT(*) FILTER (WHERE trans_time % 100 >= 60
                           OR trans_time > 2359)               AS bad_time,
       MAX(quantity)                                           AS max_quantity
FROM transaction_data;

-- The huge quantities are fuel (KIOSK-GAS), where quantity is not "items".
-- That is why the analysis uses money (sales_value), not quantity.
SELECT p.department, MAX(t.quantity) AS max_quantity, COUNT(*) AS lines
FROM transaction_data t
JOIN product p ON p.product_id = t.product_id
GROUP BY p.department
ORDER BY max_quantity DESC
LIMIT 5;


-- ---------------------------------------------------------------------
-- F. Demographics coverage: only part of the households have a profile.
-- ---------------------------------------------------------------------
SELECT COUNT(DISTINCT t.household_key)                         AS households_with_purchases,
       COUNT(DISTINCT h.household_key)                         AS with_demographics,
       ROUND(100.0 * COUNT(DISTINCT h.household_key)
                   / COUNT(DISTINCT t.household_key), 1)       AS coverage_pct
FROM transaction_data t
LEFT JOIN hh_demographic h ON h.household_key = t.household_key;


-- ---------------------------------------------------------------------
-- G. Clean views (used by 03, 04, 05)
--   v_sales   : only real sales lines (sales_value > 0 and quantity > 0)
--   v_coupon  : coupon table without duplicate rows
--   v_baskets : one row per basket (receipt)
-- ---------------------------------------------------------------------
DROP VIEW IF EXISTS v_baskets, v_sales, v_coupon CASCADE;

CREATE VIEW v_sales AS
SELECT t.*,
       p.department,
       p.commodity_desc,
       p.brand
FROM transaction_data t
JOIN product p ON p.product_id = t.product_id
WHERE t.sales_value > 0
  AND t.quantity > 0;

CREATE VIEW v_coupon AS
SELECT DISTINCT coupon_upc, product_id, campaign
FROM coupon;

CREATE VIEW v_baskets AS
SELECT basket_id,
       household_key,
       MIN(day)          AS day,
       MIN(week_no)      AS week_no,
       MIN(store_id)     AS store_id,
       SUM(sales_value)  AS basket_value,
       SUM(retail_disc)  AS card_discount,
       SUM(coupon_disc + coupon_match_disc) AS coupon_discount,
       COUNT(*)          AS lines
FROM v_sales
GROUP BY basket_id, household_key;

-- How much the cleaning removed.
SELECT (SELECT COUNT(*) FROM transaction_data)            AS raw_lines,
       (SELECT COUNT(*) FROM v_sales)                     AS clean_lines,
       (SELECT COUNT(*) FROM transaction_data)
     - (SELECT COUNT(*) FROM v_sales)                     AS removed_lines,
       (SELECT COUNT(*) FROM coupon) - (SELECT COUNT(*) FROM v_coupon) AS removed_coupon_dups;
