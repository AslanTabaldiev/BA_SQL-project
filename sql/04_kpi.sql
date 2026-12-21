-- =====================================================================
-- 04_kpi.sql
-- Four KPIs of the loyalty programme: definition + query.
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


-- KPI 3. Dormant customer share
-- Share of households with no purchase in the last 8 weeks (56 days)
-- before the end of the data (day 711). An early signal of churn.
SELECT COUNT(*)                                                    AS households,
       SUM(CASE WHEN 711 - last_day > 56 THEN 1 ELSE 0 END)        AS dormant,
       ROUND(100.0 * SUM(CASE WHEN 711 - last_day > 56 THEN 1 ELSE 0 END)
                   / COUNT(*), 1)                                  AS dormant_share_pct
FROM households;


-- KPI 4. Discount rate
-- Card + coupon discounts as a share of the full shelf price
-- (revenue + discounts): what the programme costs us in price.
SELECT ROUND(SUM(basket_value))                                     AS revenue,
       ROUND(SUM(discount))                                         AS discounts,
       ROUND(100 * SUM(discount) / (SUM(basket_value) + SUM(discount)), 1)
                                                                    AS discount_rate_pct
FROM baskets;
