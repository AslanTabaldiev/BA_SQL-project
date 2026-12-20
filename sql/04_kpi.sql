-- =====================================================================
-- 04_kpi.sql
-- Six KPIs of the loyalty programme: definition + query.
-- Uses the prepared tables from 02_data_quality.sql.
-- =====================================================================


-- KPI 1. Coupon redemption rate
-- Of all cases "a household received a campaign", the share where the
-- household used at least one coupon. Shows if our offers are attractive.
SELECT COUNT(*)                        AS household_campaigns,
       SUM(redeemed)                   AS with_redemption,
       ROUND(100 * AVG(redeemed), 1)   AS redemption_rate_pct
FROM campaign_households;


-- KPI 2. Average basket value
-- Revenue / number of baskets: how much a customer spends per trip.
SELECT ROUND(SUM(basket_value) / COUNT(*), 2) AS avg_basket
FROM baskets;


-- KPI 3. Purchase frequency
-- Baskets per active household in 4 weeks: how often customers come back.
-- KPI 2 and KPI 3 shown for the first and the last 4-week period.
-- Revenue = households x frequency x average basket.
SELECT CASE WHEN week_no <= 21 THEN 'weeks 18-21'
            ELSE 'weeks 98-101' END                           AS period,
       COUNT(DISTINCT household_key)                          AS households,
       ROUND(SUM(basket_value) / COUNT(*), 2)                 AS avg_basket,
       ROUND(1.0 * COUNT(*) / COUNT(DISTINCT household_key), 2) AS baskets_per_household
FROM baskets
WHERE week_no BETWEEN 18 AND 21
   OR week_no BETWEEN 98 AND 101
GROUP BY period
ORDER BY period;


-- KPI 4. Dormant customer share
-- Share of households with no purchase in the last 8 weeks (56 days)
-- before the end of the data (day 711). An early signal of churn.
SELECT COUNT(*)                                                    AS households,
       SUM(CASE WHEN 711 - last_day > 56 THEN 1 ELSE 0 END)        AS dormant,
       ROUND(100.0 * SUM(CASE WHEN 711 - last_day > 56 THEN 1 ELSE 0 END)
                   / COUNT(*), 1)                                  AS dormant_share_pct
FROM households;


-- KPI 5. Discount rate
-- Card + coupon discounts as a share of the full shelf price
-- (revenue + discounts): what the programme costs us in price.
SELECT ROUND(SUM(basket_value))                                     AS revenue,
       ROUND(SUM(discount))                                         AS discounts,
       ROUND(100 * SUM(discount) / (SUM(basket_value) + SUM(discount)), 1)
                                                                    AS discount_rate_pct
FROM baskets;


-- KPI 6. Revenue share of the top 20% of households
-- How concentrated revenue is. 2,500 households -> top 20% = 500.
WITH ranked AS (
    SELECT revenue,
           ROW_NUMBER() OVER (ORDER BY revenue DESC) AS place
    FROM households
)
SELECT ROUND(100 * SUM(CASE WHEN place <= 500 THEN revenue ELSE 0 END)
                 / SUM(revenue), 1)                                 AS top20_share_pct
FROM ranked;
