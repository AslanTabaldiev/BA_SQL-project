-- =====================================================================
-- 05_summary_report.sql
-- Summary report for the manager, built with SQL only.
--   Part 1. KPI scorecard
--   Part 2. First vs last 4-week period
--   Part 3. Campaign types
--   Part 4. Customer base health
-- Uses the prepared tables from 02_data_quality.sql.
-- =====================================================================


-- Part 1. KPI scorecard: all six KPIs in one table (UNION ALL)
WITH ranked AS (
    SELECT revenue, ROW_NUMBER() OVER (ORDER BY revenue DESC) AS place
    FROM households
)
SELECT 'KPI 1. Coupon redemption rate, %' AS kpi,
       ROUND(100 * AVG(redeemed), 1)      AS value
FROM campaign_households
UNION ALL
SELECT 'KPI 2. Average basket, $',
       ROUND(SUM(basket_value) / COUNT(*), 2)
FROM baskets
UNION ALL
SELECT 'KPI 3. Baskets per household per 4 weeks (weeks 98-101)',
       ROUND(1.0 * COUNT(*) / COUNT(DISTINCT household_key), 2)
FROM baskets
WHERE week_no BETWEEN 98 AND 101
UNION ALL
SELECT 'KPI 4. Dormant households, %',
       ROUND(100.0 * SUM(CASE WHEN 711 - last_day > 56 THEN 1 ELSE 0 END) / COUNT(*), 1)
FROM households
UNION ALL
SELECT 'KPI 5. Discount rate, %',
       ROUND(100 * SUM(discount) / (SUM(basket_value) + SUM(discount)), 1)
FROM baskets
UNION ALL
SELECT 'KPI 6. Revenue share of top 20% households, %',
       ROUND(100 * SUM(CASE WHEN place <= 500 THEN revenue ELSE 0 END) / SUM(revenue), 1)
FROM ranked;


-- Part 2. First vs last 4-week period: where does revenue growth come from?
SELECT CASE WHEN week_no <= 21 THEN 'weeks 18-21'
            ELSE 'weeks 98-101' END                             AS period,
       ROUND(SUM(basket_value))                                 AS revenue,
       COUNT(DISTINCT household_key)                            AS households,
       ROUND(1.0 * COUNT(*) / COUNT(DISTINCT household_key), 2) AS baskets_per_household,
       ROUND(SUM(basket_value) / COUNT(*), 2)                   AS avg_basket,
       ROUND(100 * SUM(discount) / (SUM(basket_value) + SUM(discount)), 1) AS discount_rate_pct
FROM baskets
WHERE week_no BETWEEN 18 AND 21
   OR week_no BETWEEN 98 AND 101
GROUP BY period
ORDER BY period;


-- Part 3. Campaign types: reach, redemption rate, and how the spend of
-- redeemers changed during the campaign (vs the same days before it).
WITH reach AS (
    SELECT campaign_type,
           COUNT(DISTINCT campaign)        AS campaigns,
           COUNT(*)                        AS households_reached,
           ROUND(100 * AVG(redeemed), 1)   AS redemption_rate_pct
    FROM campaign_households
    GROUP BY campaign_type
),
spend AS (
    SELECT ch.campaign_type,
           SUM(CASE WHEN b.day < ch.start_day THEN b.basket_value ELSE 0 END)  AS spend_before,
           SUM(CASE WHEN b.day >= ch.start_day THEN b.basket_value ELSE 0 END) AS spend_during
    FROM campaign_households ch
    JOIN baskets b
      ON b.household_key = ch.household_key
     AND b.day BETWEEN ch.start_day - (ch.end_day - ch.start_day + 1) AND ch.end_day
    WHERE ch.redeemed = 1
    GROUP BY ch.campaign_type
)
SELECT r.campaign_type,
       r.campaigns,
       r.households_reached,
       r.redemption_rate_pct,
       ROUND(100 * (s.spend_during / s.spend_before - 1), 1) AS redeemers_spend_change_pct
FROM reach r
JOIN spend s ON s.campaign_type = r.campaign_type
ORDER BY r.redemption_rate_pct DESC;


-- Part 4. Customer base health: value tier x activity status
WITH ranked AS (
    SELECT revenue,
           last_day,
           ROW_NUMBER() OVER (ORDER BY revenue DESC) AS place
    FROM households
)
SELECT CASE WHEN place <= 500  THEN '1. Top 20%'
            WHEN place <= 1500 THEN '2. Middle 40%'
            ELSE '3. Bottom 40%' END                                    AS value_tier,
       COUNT(*)                                                         AS households,
       SUM(CASE WHEN 711 - last_day <= 28 THEN 1 ELSE 0 END)            AS active,
       SUM(CASE WHEN 711 - last_day BETWEEN 29 AND 56 THEN 1 ELSE 0 END) AS at_risk,
       SUM(CASE WHEN 711 - last_day > 56 THEN 1 ELSE 0 END)             AS dormant,
       ROUND(SUM(revenue))                                              AS revenue
FROM ranked
GROUP BY value_tier
ORDER BY value_tier;
