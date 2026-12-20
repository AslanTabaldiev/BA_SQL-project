-- =====================================================================
-- 04_kpi.sql
-- Six KPIs for the loyalty programme. Each KPI: definition + query.
-- Needs the views from 02_data_quality.sql.
-- =====================================================================


-- ---------------------------------------------------------------------
-- KPI 1. Coupon redemption rate
-- Of all "household received a campaign" cases, the share where the
-- household used at least one coupon of that campaign. Shows whether
-- the coupons we send are interesting enough to be used.
-- ---------------------------------------------------------------------
SELECT COUNT(*)                                                    AS household_campaigns,
       COUNT(*) FILTER (WHERE r.household_key IS NOT NULL)         AS with_redemption,
       ROUND(100.0 * COUNT(*) FILTER (WHERE r.household_key IS NOT NULL)
                   / COUNT(*), 1)                                  AS redemption_rate_pct
FROM campaign_table c
LEFT JOIN (SELECT DISTINCT household_key, campaign FROM coupon_redempt) r
       ON r.household_key = c.household_key
      AND r.campaign      = c.campaign;


-- ---------------------------------------------------------------------
-- KPI 2. Average basket value (average check)
-- Revenue divided by the number of baskets (receipts). Shows how much
-- a customer spends in one shopping trip.
-- KPI 3. Purchase frequency
-- Baskets per active household per 4-week period. Shows how often our
-- customers come back; together with KPI 2 it explains revenue:
-- revenue = households x frequency x average basket.
-- Both are shown for the first and the last 4-week period (weeks 18-21
-- vs 98-101) to see the direction.
-- ---------------------------------------------------------------------
WITH periods AS (
    SELECT (week_no - 18) / 4 + 1          AS period_no,
           SUM(basket_value)               AS revenue,
           COUNT(*)                        AS baskets,
           COUNT(DISTINCT household_key)   AS households
    FROM v_baskets
    WHERE week_no BETWEEN 18 AND 101
    GROUP BY (week_no - 18) / 4 + 1
)
SELECT period_no,
       households,
       ROUND(revenue / baskets, 2)                 AS avg_basket,
       ROUND(1.0 * baskets / households, 2)        AS baskets_per_household
FROM periods
WHERE period_no IN (1, (SELECT MAX(period_no) FROM periods))
UNION ALL
SELECT NULL,                                      -- whole period, all weeks
       COUNT(DISTINCT household_key),
       ROUND(SUM(basket_value) / COUNT(*), 2),
       NULL
FROM v_baskets
ORDER BY period_no NULLS LAST;


-- ---------------------------------------------------------------------
-- KPI 4. Dormant customer share
-- Share of households with no purchase in the last 8 weeks of the data
-- (more than 56 days before day 711). An early signal of churn: a
-- household that usually shops every week and disappears for two months
-- is probably shopping somewhere else.
-- ---------------------------------------------------------------------
WITH last_visit AS (
    SELECT household_key, MAX(day) AS last_day
    FROM v_baskets
    GROUP BY household_key
)
SELECT COUNT(*)                                                   AS households,
       COUNT(*) FILTER (WHERE 711 - last_day > 56)                AS dormant,
       ROUND(100.0 * COUNT(*) FILTER (WHERE 711 - last_day > 56)
                   / COUNT(*), 1)                                 AS dormant_share_pct
FROM last_visit;


-- ---------------------------------------------------------------------
-- KPI 5. Discount rate
-- Loyalty-card and coupon discounts as a share of the full shelf price
-- (revenue + discounts). Shows how much margin the programme costs.
-- ---------------------------------------------------------------------
SELECT ROUND(SUM(sales_value))                                     AS revenue,
       ROUND(-SUM(retail_disc))                                    AS card_discount,
       ROUND(-SUM(coupon_disc + coupon_match_disc))                AS coupon_discount,
       ROUND(100.0 * -SUM(retail_disc + coupon_disc + coupon_match_disc)
             / (SUM(sales_value) - SUM(retail_disc + coupon_disc + coupon_match_disc)), 1)
                                                                   AS discount_rate_pct
FROM v_sales;


-- ---------------------------------------------------------------------
-- KPI 6. Revenue share of the top 20% of households
-- How concentrated revenue is. A high value means losing a few best
-- customers would hurt a lot, so they need the most retention effort.
-- ---------------------------------------------------------------------
WITH hh AS (
    SELECT household_key,
           SUM(basket_value)                                  AS revenue,
           NTILE(5) OVER (ORDER BY SUM(basket_value) DESC)    AS quintile
    FROM v_baskets
    GROUP BY household_key
)
SELECT ROUND(100.0 * SUM(revenue) FILTER (WHERE quintile = 1)
                   / SUM(revenue), 1)                         AS top20_revenue_share_pct
FROM hh;
