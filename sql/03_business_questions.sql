-- =====================================================================
-- 03_business_questions.sql
-- Eight questions from the Head of Loyalty Marketing.
-- Uses the prepared tables from 02_data_quality.sql:
--   sales, baskets, households, campaign_households.
-- Revenue = SUM(sales_value), the money the retailer receives.
-- =====================================================================


-- =====================================================================
-- Q1. "Is the business growing? Show me revenue by month and how each
--      month compares to the previous one."
-- A "month" = 4 weeks. Weeks 18-101 = 21 periods.
-- (week_no - 18) / 4 + 1 is integer division: weeks 18-21 -> 1, 22-25 -> 2 ...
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
       ROUND(revenue)                                      AS revenue,
       households,
       ROUND(revenue / baskets, 2)                         AS avg_basket,
       ROUND(100 * (revenue / LAG(revenue) OVER (ORDER BY period) - 1), 1)
                                                           AS change_vs_prev_pct,
       ROUND(AVG(revenue) OVER (ORDER BY period
             ROWS BETWEEN 2 PRECEDING AND CURRENT ROW))    AS moving_avg_3
FROM periods
ORDER BY period;


-- =====================================================================
-- Q2. "We run three types of campaigns. Which type actually makes
--      customers use coupons, taking into account how many households
--      each campaign reaches?"
-- Redemption rate = households that used a coupon / households reached.
-- redeemed is 1 or 0, so AVG(redeemed) is the share of redeemers.
-- =====================================================================
SELECT campaign_type,
       COUNT(DISTINCT campaign)                         AS campaigns,
       COUNT(*)                                         AS households_reached,
       COUNT(*) / COUNT(DISTINCT campaign)              AS reach_per_campaign,
       SUM(redeemed)                                    AS redeemed,
       ROUND(100 * AVG(redeemed), 1)                    AS redemption_rate_pct
FROM campaign_households
GROUP BY campaign_type
ORDER BY redemption_rate_pct DESC;

-- Q2b. The same for every campaign: which ones are the weakest?
SELECT campaign_type,
       campaign,
       end_day - start_day + 1                          AS days,
       COUNT(*)                                         AS households_reached,
       ROUND(100 * AVG(redeemed), 1)                    AS redemption_rate_pct
FROM campaign_households
GROUP BY campaign_type, campaign, start_day, end_day
ORDER BY campaign_type, redemption_rate_pct DESC;


-- =====================================================================
-- Q3. "Do customers who use our coupons spend more than others?
--      Is it worth sending campaigns at all?"
-- Weekly spend = revenue / weeks between first and last purchase.
-- =====================================================================
SELECT CASE WHEN redeemed = 1 THEN '1. Redeemed coupons'
            WHEN targeted = 1 THEN '2. Got campaigns, never redeemed'
            ELSE '3. Never got a campaign' END        AS customer_group,
       COUNT(*)                                       AS households,
       ROUND(SUM(revenue))                            AS revenue,
       ROUND(AVG(revenue / active_weeks), 2)          AS avg_weekly_spend,
       ROUND(SUM(revenue) / SUM(baskets), 2)          AS avg_basket
FROM households
GROUP BY customer_group
ORDER BY customer_group;

-- Q3b. The groups above are not comparable: campaigns are sent mostly to
-- customers who already spend a lot. A fairer check compares each
-- household with ITSELF: spend during the campaign vs the same number
-- of days just before it.
WITH spend AS (
    SELECT ch.campaign_type,
           ch.redeemed,
           CASE WHEN b.day < ch.start_day THEN b.basket_value ELSE 0 END AS spend_before,
           CASE WHEN b.day >= ch.start_day THEN b.basket_value ELSE 0 END AS spend_during
    FROM campaign_households ch
    JOIN baskets b
      ON b.household_key = ch.household_key
     AND b.day BETWEEN ch.start_day - (ch.end_day - ch.start_day + 1) AND ch.end_day
)
SELECT campaign_type,
       CASE WHEN redeemed = 1 THEN 'Redeemed' ELSE 'Did not redeem' END AS customer_group,
       ROUND(SUM(spend_before))                                  AS spend_before,
       ROUND(SUM(spend_during))                                  AS spend_during,
       ROUND(100 * (SUM(spend_during) / SUM(spend_before) - 1), 1) AS change_pct
FROM spend
GROUP BY campaign_type, redeemed
ORDER BY campaign_type, redeemed DESC;


-- =====================================================================
-- Q4. "How much money do we give away through the loyalty card and
--      coupons, and in which departments is it the biggest share?"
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
-- Q5. "Which product categories do customers buy with coupons the most?"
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
-- Q6. "How many of our customers have gone quiet, and how much money
--      did they bring before?"
-- The data ends on day 711. Days since the last purchase:
--   Active <= 28 days, At risk 29-56 days, Dormant > 56 days (8 weeks).
-- Days between visits = (last day - first day) / (shopping days - 1).
-- =====================================================================
SELECT CASE WHEN 711 - last_day <= 28 THEN '1. Active'
            WHEN 711 - last_day <= 56 THEN '2. At risk'
            ELSE '3. Dormant' END                                AS status,
       COUNT(*)                                                  AS households,
       ROUND(SUM(revenue))                                       AS revenue,
       ROUND(AVG(revenue / active_weeks), 2)                     AS avg_weekly_spend,
       ROUND(AVG(1.0 * (last_day - first_day) / NULLIF(shop_days - 1, 0)), 1)
                                                                 AS avg_days_between_visits
FROM households
GROUP BY status
ORDER BY status;


-- =====================================================================
-- Q7. "Which customer segments are the most valuable for us — by income
--      and by family type?"
-- Only 801 of 2,500 households have demographics ('No data' = missing).
-- =====================================================================
SELECT CASE WHEN income_desc IN ('Under 15K', '15-24K', '25-34K')  THEN '1. Under 35K'
            WHEN income_desc IN ('35-49K', '50-74K')               THEN '2. 35-74K'
            WHEN income_desc IN ('75-99K', '100-124K', '125-149K') THEN '3. 75-149K'
            ELSE '4. 150K+' END                                    AS income_group,
       COUNT(*)                                                    AS households,
       ROUND(AVG(revenue / active_weeks), 2)                       AS avg_weekly_spend,
       ROUND(SUM(revenue) / SUM(baskets), 2)                       AS avg_basket,
       ROUND(AVG(1.0 * baskets / active_weeks), 2)                 AS visits_per_week
FROM households
WHERE income_desc <> 'No data'
GROUP BY income_group
ORDER BY income_group;

-- Q7b. By family type
SELECT hh_comp_desc                                                AS family_type,
       COUNT(*)                                                    AS households,
       ROUND(AVG(revenue / active_weeks), 2)                       AS avg_weekly_spend,
       ROUND(SUM(revenue) / SUM(baskets), 2)                       AS avg_basket
FROM households
WHERE hh_comp_desc <> 'No data'
GROUP BY hh_comp_desc
ORDER BY avg_weekly_spend DESC;


-- =====================================================================
-- Q8. "How much do we depend on our best customers?"
-- ROW_NUMBER puts households in order by revenue (1 = the best).
-- 2,500 households: top 10% = places 1-250, top 20% = 1-500.
-- =====================================================================
WITH ranked AS (
    SELECT household_key,
           revenue,
           targeted,
           ROW_NUMBER() OVER (ORDER BY revenue DESC) AS place
    FROM households
),
tiers AS (
    SELECT CASE WHEN place <= 250  THEN '1. Top 10%'
                WHEN place <= 500  THEN '2. Next 10%'
                WHEN place <= 1250 THEN '3. Next 30%'
                ELSE '4. Bottom 50%' END             AS tier,
           COUNT(*)                                  AS households,
           SUM(revenue)                              AS revenue,
           ROUND(100 * AVG(targeted), 1)             AS got_campaigns_pct
    FROM ranked
    GROUP BY tier
)
SELECT tier,
       households,
       ROUND(revenue)                                               AS revenue,
       ROUND(100 * revenue / SUM(revenue) OVER (), 1)               AS share_of_revenue_pct,
       ROUND(100 * SUM(revenue) OVER (ORDER BY tier)
                 / SUM(revenue) OVER (), 1)                         AS cumulative_share_pct,
       got_campaigns_pct
FROM tiers
ORDER BY tier;
