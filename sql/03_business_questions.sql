-- =====================================================================
-- 03_business_questions.sql
-- Eight questions from the Head of Loyalty Marketing.
-- Uses the prepared tables from 02_data_quality.sql:
--   sales, baskets, households, campaign_households.
-- Revenue = SUM(sales_value), the money the retailer receives.
-- =====================================================================


-- =====================================================================
-- Q1. "How does our revenue change from month to month?"
-- A "month" = 4 weeks. Weeks 18-101 = 21 periods.
-- (week_no - 18) / 4 + 1 is integer division: weeks 18-21 -> 1, 22-25 -> 2 ...
-- LAG takes the revenue of the previous period.
-- =====================================================================
WITH periods AS (
    SELECT (week_no - 18) / 4 + 1        AS period,
           SUM(basket_value)             AS revenue,
           COUNT(*)                      AS baskets,
           COUNT(DISTINCT household_key) AS households
    FROM baskets
    WHERE week_no BETWEEN 18 AND 101
    GROUP BY period
)
SELECT period,
       ROUND(revenue)                                   AS revenue,
       households,
       ROUND(revenue / baskets, 2)                      AS avg_basket,
       ROUND(100 * (revenue / LAG(revenue) OVER (ORDER BY period) - 1), 1)
                                                        AS change_vs_prev_pct
FROM periods
ORDER BY period;


-- =====================================================================
-- Q2. "Which type of campaign makes customers use coupons most often?"
-- Redemption rate = households that used a coupon / households reached.
-- redeemed is 1 or 0, so AVG(redeemed) is the share of redeemers.
-- =====================================================================
SELECT campaign_type,
       COUNT(DISTINCT campaign)          AS campaigns,
       COUNT(*)                          AS households_reached,
       SUM(redeemed)                     AS redeemed,
       ROUND(100 * AVG(redeemed), 1)     AS redemption_rate_pct
FROM campaign_households
GROUP BY campaign_type
ORDER BY redemption_rate_pct DESC;


-- =====================================================================
-- Q3. "Do customers spend more during a campaign if they used a coupon?"
-- Each household is compared with ITSELF: spend during the campaign vs
-- spend in the same number of days just before it
-- (from before_start_day to end_day, see 02).
-- =====================================================================
WITH spend AS (
    SELECT ch.campaign_type,
           ch.redeemed,
           CASE WHEN b.day < ch.start_day  THEN b.basket_value ELSE 0 END AS spend_before,
           CASE WHEN b.day >= ch.start_day THEN b.basket_value ELSE 0 END AS spend_during
    FROM campaign_households ch
    JOIN baskets b
      ON b.household_key = ch.household_key
     AND b.day BETWEEN ch.before_start_day AND ch.end_day
)
SELECT campaign_type,
       CASE WHEN redeemed = 1 THEN 'Redeemed' ELSE 'Did not redeem' END AS customer_group,
       ROUND(SUM(spend_before))                                    AS spend_before,
       ROUND(SUM(spend_during))                                    AS spend_during,
       ROUND(100 * (SUM(spend_during) / SUM(spend_before) - 1), 1) AS change_pct
FROM spend
GROUP BY campaign_type, redeemed
ORDER BY campaign_type, redeemed DESC;


-- =====================================================================
-- Q4. "In which departments do we give the biggest discounts?"
-- Discount rate = discounts / (revenue + discounts) = share of the full
-- shelf price the customer did not pay. Discounts are negative -> "-".
-- =====================================================================
WITH dept AS (
    SELECT department,
           SUM(sales_value)                         AS revenue,
           -SUM(retail_disc)                        AS card_discount,
           -SUM(coupon_disc + coupon_match_disc)    AS coupon_discount
    FROM sales
    GROUP BY department
    HAVING SUM(sales_value) > 20000           -- skip tiny departments
)
SELECT department,
       ROUND(revenue)                                                 AS revenue,
       ROUND(100 * revenue / SUM(revenue) OVER (), 1)                 AS share_of_revenue_pct,
       ROUND(card_discount)                                           AS card_discount,
       ROUND(coupon_discount)                                         AS coupon_discount,
       ROUND(100 * (card_discount + coupon_discount)
                 / (revenue + card_discount + coupon_discount), 1)    AS discount_rate_pct
FROM dept
ORDER BY revenue DESC;


-- =====================================================================
-- Q5. "Which product categories do customers buy with coupons most often?"
-- A line was bought with a coupon if coupon_disc < 0.
-- =====================================================================
SELECT department,
       commodity_desc,
       COUNT(*)                                                    AS lines,
       SUM(CASE WHEN coupon_disc < 0 THEN 1 ELSE 0 END)            AS coupon_lines,
       ROUND(100.0 * SUM(CASE WHEN coupon_disc < 0 THEN 1 ELSE 0 END)
                   / COUNT(*), 2)                                  AS coupon_lines_pct
FROM sales
GROUP BY department, commodity_desc
ORDER BY coupon_lines DESC
LIMIT 15;


-- =====================================================================
-- Q6. "How many customers have stopped shopping with us?"
-- The data ends on day 711. Days since the last purchase:
--   Active <= 28 days, At risk 29-56 days, Dormant > 56 days (8 weeks).
-- =====================================================================
SELECT CASE WHEN 711 - last_day <= 28 THEN '1. Active'
            WHEN 711 - last_day <= 56 THEN '2. At risk'
            ELSE '3. Dormant' END                       AS status,
       COUNT(*)                                         AS households,
       ROUND(SUM(revenue))                              AS revenue,
       ROUND(AVG(revenue / active_weeks), 2)            AS avg_weekly_spend
FROM households
GROUP BY status
ORDER BY status;


-- =====================================================================
-- Q7. "Which income group brings us the most money per customer?"
-- Only 801 of 2,500 households have demographics ('No data' = missing).
-- Weekly spend = revenue / weeks between first and last purchase.
-- =====================================================================
SELECT CASE WHEN income_desc IN ('Under 15K', '15-24K', '25-34K')  THEN '1. Under 35K'
            WHEN income_desc IN ('35-49K', '50-74K')               THEN '2. 35-74K'
            WHEN income_desc IN ('75-99K', '100-124K', '125-149K') THEN '3. 75-149K'
            ELSE '4. 150K+' END                                    AS income_group,
       COUNT(*)                                                    AS households,
       ROUND(AVG(revenue / active_weeks), 2)                       AS avg_weekly_spend,
       ROUND(SUM(revenue) / SUM(baskets), 2)                       AS avg_basket
FROM households
WHERE income_desc <> 'No data'
GROUP BY income_group
ORDER BY income_group;


-- =====================================================================
-- Q8. "What share of revenue comes from our best customers, and do they
--      get our campaigns?"
-- ROW_NUMBER puts households in order by revenue (1 = the best).
-- 2,500 households: top 10% = places 1-250, next 10% = 251-500.
-- =====================================================================
WITH ranked AS (
    SELECT revenue,
           targeted,
           ROW_NUMBER() OVER (ORDER BY revenue DESC) AS place
    FROM households
)
SELECT CASE WHEN place <= 250 THEN '1. Top 10%'
            WHEN place <= 500 THEN '2. Next 10%'
            ELSE '3. Other 80%' END                                AS tier,
       COUNT(*)                                                    AS households,
       ROUND(SUM(revenue))                                         AS revenue,
       ROUND(100 * SUM(revenue) / (SELECT SUM(revenue) FROM households), 1)
                                                                   AS share_of_revenue_pct,
       ROUND(100 * AVG(targeted), 1)                               AS got_campaigns_pct
FROM ranked
GROUP BY tier
ORDER BY tier;
