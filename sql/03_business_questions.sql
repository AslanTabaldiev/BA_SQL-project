-- =====================================================================
-- 03_business_questions.sql
-- Eight questions from the Head of Loyalty Marketing.
-- Needs the views from 02_data_quality.sql (v_sales, v_baskets, v_coupon).
--
-- Notes on the data:
--   * day 1..711 and week 1..102 are numbers, not dates (about 2 years).
--   * weeks 1-17 are a ramp-up of the customer panel, week 102 is only
--     6 days, so trends use weeks 18-101 (21 periods of 4 weeks).
--   * "revenue" = SUM(sales_value), the money the retailer receives.
-- =====================================================================


-- =====================================================================
-- Q1. "Is the business growing? Show me revenue and active customers
--      by month, and how each month compares to the previous one."
-- Technique: CTE, GROUP BY, window functions LAG and moving AVG.
-- A "month" here is a 4-week period.
-- =====================================================================
WITH periods AS (
    SELECT (week_no - 18) / 4 + 1          AS period_no,
           MIN(week_no)                    AS from_week,
           MAX(week_no)                    AS to_week,
           SUM(basket_value)               AS revenue,
           COUNT(*)                        AS baskets,
           COUNT(DISTINCT household_key)   AS active_households
    FROM v_baskets
    WHERE week_no BETWEEN 18 AND 101
    GROUP BY (week_no - 18) / 4 + 1
)
SELECT period_no,
       from_week || '-' || to_week                           AS weeks,
       ROUND(revenue)                                        AS revenue,
       active_households,
       ROUND(revenue / baskets, 2)                           AS avg_basket,
       ROUND(100.0 * (revenue - LAG(revenue) OVER w)
                   / LAG(revenue) OVER w, 1)                 AS revenue_change_pct,
       active_households - LAG(active_households) OVER w     AS households_change,
       ROUND(AVG(revenue) OVER (ORDER BY period_no
             ROWS BETWEEN 2 PRECEDING AND CURRENT ROW))      AS revenue_3m_avg
FROM periods
WINDOW w AS (ORDER BY period_no)
ORDER BY period_no;


-- =====================================================================
-- Q2. "We run three types of campaigns. Which type actually makes
--      customers use coupons, once we account for how many households
--      each campaign reaches?"
-- Redemption rate = households that used >= 1 coupon of the campaign
--                   / households that received the campaign.
-- Technique: CTEs, LEFT JOIN, GROUP BY.
-- =====================================================================
WITH targeted AS (           -- households that received each campaign
    SELECT campaign, COUNT(DISTINCT household_key) AS targeted_hh
    FROM campaign_table
    GROUP BY campaign
),
redeemed AS (                -- households that used a coupon of the campaign
    SELECT campaign,
           COUNT(DISTINCT household_key) AS redeeming_hh,
           COUNT(*)                      AS redemptions
    FROM coupon_redempt
    GROUP BY campaign
),
coupons AS (                 -- how many products the campaign coupons cover
    SELECT campaign, COUNT(DISTINCT product_id) AS products_on_coupon
    FROM v_coupon
    GROUP BY campaign
)
SELECT d.description                                         AS campaign_type,
       COUNT(*)                                              AS campaigns,
       ROUND(AVG(d.end_day - d.start_day + 1))               AS avg_days,
       SUM(t.targeted_hh)                                    AS targeted_hh,
       ROUND(AVG(t.targeted_hh))                             AS avg_reach_per_campaign,
       SUM(COALESCE(r.redeeming_hh, 0))                      AS redeeming_hh,
       ROUND(100.0 * SUM(COALESCE(r.redeeming_hh, 0))
                   / SUM(t.targeted_hh), 1)                  AS redemption_rate_pct,
       SUM(COALESCE(r.redemptions, 0))                       AS redemptions,
       ROUND(1.0 * SUM(COALESCE(r.redemptions, 0))
                 / NULLIF(SUM(r.redeeming_hh), 0), 2)        AS coupons_per_redeemer,
       ROUND(AVG(c.products_on_coupon))                      AS avg_products_on_coupon
FROM campaign_desc d
JOIN targeted      t ON t.campaign = d.campaign
LEFT JOIN redeemed r ON r.campaign = d.campaign
LEFT JOIN coupons  c ON c.campaign = d.campaign
GROUP BY d.description
ORDER BY redemption_rate_pct DESC;

-- Q2b. Same metric for every campaign, ranked inside its type.
-- Technique: window functions RANK and AVG ... OVER (PARTITION BY).
WITH per_campaign AS (
    SELECT d.campaign,
           d.description,
           d.end_day - d.start_day + 1                       AS days,
           COUNT(DISTINCT ct.household_key)                  AS targeted_hh,
           COUNT(DISTINCT cr.household_key)                  AS redeeming_hh
    FROM campaign_desc d
    JOIN campaign_table ct      ON ct.campaign = d.campaign
    LEFT JOIN coupon_redempt cr ON cr.campaign = d.campaign
                               AND cr.household_key = ct.household_key
    GROUP BY d.campaign, d.description, d.start_day, d.end_day
)
SELECT description AS campaign_type,
       campaign,
       days,
       targeted_hh,
       redeeming_hh,
       ROUND(100.0 * redeeming_hh / targeted_hh, 1)          AS redemption_rate_pct,
       RANK() OVER (PARTITION BY description
                    ORDER BY 1.0 * redeeming_hh / targeted_hh DESC) AS rank_in_type,
       ROUND(AVG(100.0 * redeeming_hh / targeted_hh)
             OVER (PARTITION BY description), 1)             AS type_avg_rate_pct
FROM per_campaign
ORDER BY description, rank_in_type;


-- =====================================================================
-- Q3. "Do customers who use our coupons spend more than customers who
--      don't? Is it worth sending campaigns at all?"
-- Three groups: received a campaign and redeemed / received but never
-- redeemed / never received any campaign.
-- Weekly spend = total spend / weeks between first and last purchase,
-- so customers who joined later are not penalised.
-- Technique: CTEs, LEFT JOIN, CASE, GROUP BY.
-- =====================================================================
WITH hh AS (
    SELECT household_key,
           SUM(basket_value)                 AS revenue,
           COUNT(*)                          AS baskets,
           MAX(week_no) - MIN(week_no) + 1   AS active_weeks
    FROM v_baskets
    GROUP BY household_key
),
groups AS (
    SELECT hh.*,
           CASE
             WHEN EXISTS (SELECT 1 FROM coupon_redempt r
                          WHERE r.household_key = hh.household_key)
               THEN '1. Targeted & redeemed'
             WHEN EXISTS (SELECT 1 FROM campaign_table c
                          WHERE c.household_key = hh.household_key)
               THEN '2. Targeted, never redeemed'
             ELSE '3. Never targeted'
           END AS customer_group
    FROM hh
)
SELECT customer_group,
       COUNT(*)                                               AS households,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)     AS share_of_hh_pct,
       ROUND(100.0 * SUM(revenue) / SUM(SUM(revenue)) OVER (), 1) AS share_of_revenue_pct,
       ROUND(AVG(revenue / active_weeks), 2)                  AS avg_weekly_spend,
       ROUND(AVG(1.0 * baskets / active_weeks), 2)            AS avg_visits_per_week,
       ROUND(SUM(revenue) / SUM(baskets), 2)                  AS avg_basket
FROM groups
GROUP BY customer_group
ORDER BY customer_group;

-- Q3b. The groups above are not comparable: campaigns are sent mostly to
-- heavy shoppers (see Q8). A fairer check compares each targeted household
-- with ITSELF: weekly spend during the campaign vs. the same number of
-- days right before the campaign.
-- Technique: CTEs, EXISTS, SUM ... FILTER, GROUP BY.
WITH targeted AS (
    SELECT ct.household_key,
           d.campaign,
           d.description,
           d.start_day,
           d.end_day,
           d.end_day - d.start_day + 1 AS days,
           EXISTS (SELECT 1 FROM coupon_redempt r
                   WHERE r.campaign = d.campaign
                     AND r.household_key = ct.household_key) AS redeemed
    FROM campaign_table ct
    JOIN campaign_desc d ON d.campaign = ct.campaign
),
spend AS (
    SELECT t.description,
           t.redeemed,
           t.days,
           COALESCE(SUM(b.basket_value) FILTER (
               WHERE b.day BETWEEN t.start_day - t.days AND t.start_day - 1), 0) AS spend_before,
           COALESCE(SUM(b.basket_value) FILTER (
               WHERE b.day BETWEEN t.start_day AND t.end_day), 0)              AS spend_during
    FROM targeted t
    LEFT JOIN v_baskets b ON b.household_key = t.household_key
                         AND b.day BETWEEN t.start_day - t.days AND t.end_day
    GROUP BY t.description, t.campaign, t.household_key, t.redeemed, t.days
)
SELECT description                                              AS campaign_type,
       CASE WHEN redeemed THEN 'Redeemed' ELSE 'Did not redeem' END AS customer_group,
       COUNT(*)                                                 AS household_campaigns,
       ROUND(SUM(spend_before) / SUM(days) * 7, 2)              AS weekly_spend_before,
       ROUND(SUM(spend_during) / SUM(days) * 7, 2)              AS weekly_spend_during,
       ROUND(100.0 * (SUM(spend_during) - SUM(spend_before))
                   / SUM(spend_before), 1)                      AS change_pct
FROM spend
GROUP BY description, redeemed
ORDER BY description, redeemed DESC;


-- =====================================================================
-- Q4. "How much money do we give away through the loyalty card and
--      coupons, and in which departments is it the biggest share?"
-- Discount rate = discounts / (revenue + discounts), i.e. the share of
-- the shelf price the customer did not pay.
-- Technique: GROUP BY, HAVING, SUM() OVER () for share of total.
-- =====================================================================
SELECT department,
       ROUND(SUM(sales_value))                                    AS revenue,
       ROUND(100.0 * SUM(sales_value) / SUM(SUM(sales_value)) OVER (), 1)
                                                                  AS share_of_revenue_pct,
       ROUND(-SUM(retail_disc))                                   AS card_discount,
       ROUND(-SUM(coupon_disc + coupon_match_disc))               AS coupon_discount,
       ROUND(100.0 * -SUM(retail_disc + coupon_disc + coupon_match_disc)
             / (SUM(sales_value) - SUM(retail_disc + coupon_disc + coupon_match_disc)), 1)
                                                                  AS discount_rate_pct,
       ROUND(100.0 * COUNT(*) FILTER (WHERE retail_disc < 0) / COUNT(*), 1)
                                                                  AS lines_on_card_promo_pct
FROM v_sales
GROUP BY department
HAVING SUM(sales_value) > 20000          -- ignore tiny departments
ORDER BY revenue DESC;


-- =====================================================================
-- Q5. "Which product categories do customers buy with coupons the most?
--      Where do coupons really drive purchases?"
-- Technique: CTE, FILTER, DENSE_RANK window function.
-- =====================================================================
WITH by_commodity AS (
    SELECT department,
           commodity_desc,
           COUNT(*)                                          AS lines,
           COUNT(*) FILTER (WHERE coupon_disc < 0)           AS coupon_lines,
           SUM(sales_value)                                  AS revenue,
           -SUM(coupon_disc + coupon_match_disc)             AS coupon_discount
    FROM v_sales
    GROUP BY department, commodity_desc
)
SELECT DENSE_RANK() OVER (ORDER BY coupon_lines DESC)        AS rank_by_coupon_use,
       department,
       commodity_desc,
       coupon_lines,
       ROUND(100.0 * coupon_lines / lines, 2)                AS coupon_lines_pct,
       ROUND(100.0 * coupon_lines / SUM(coupon_lines) OVER (), 1)
                                                             AS share_of_all_coupon_use_pct,
       ROUND(revenue)                                        AS revenue,
       ROUND(coupon_discount)                                AS coupon_discount
FROM by_commodity
WHERE coupon_lines > 0
ORDER BY rank_by_coupon_use
LIMIT 15;


-- =====================================================================
-- Q6. "How many of our customers have gone quiet, and how much money
--      did they bring before they stopped?"
-- Status by days since the last purchase (data ends on day 711):
--   Active   : bought in the last 4 weeks (28 days)
--   At risk  : last purchase 29-56 days ago
--   Dormant  : no purchase for more than 56 days (8 weeks)
-- Also shows the typical gap between two visits (LAG).
-- Technique: CTEs, window function LAG, PERCENTILE_CONT, CASE.
-- =====================================================================
WITH visits AS (                     -- one row per shopping day
    SELECT DISTINCT household_key, day
    FROM v_baskets
),
gaps AS (
    SELECT household_key,
           day - LAG(day) OVER (PARTITION BY household_key ORDER BY day) AS gap_days
    FROM visits
),
hh_gap AS (
    SELECT household_key,
           PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY gap_days) AS median_gap
    FROM gaps
    WHERE gap_days IS NOT NULL
    GROUP BY household_key
),
hh AS (
    SELECT household_key,
           711 - MAX(day)                       AS days_since_last,
           SUM(basket_value)                    AS revenue,
           SUM(basket_value)
             / (MAX(week_no) - MIN(week_no) + 1) AS weekly_spend
    FROM v_baskets
    GROUP BY household_key
),
status AS (
    SELECT hh.*,
           g.median_gap,
           CASE WHEN days_since_last <= 28 THEN '1. Active'
                WHEN days_since_last <= 56 THEN '2. At risk'
                ELSE                            '3. Dormant'
           END AS customer_status
    FROM hh
    LEFT JOIN hh_gap g ON g.household_key = hh.household_key
)
SELECT customer_status,
       COUNT(*)                                               AS households,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)     AS share_of_hh_pct,
       ROUND(SUM(revenue))                                    AS lifetime_revenue,
       ROUND(100.0 * SUM(revenue) / SUM(SUM(revenue)) OVER (), 1) AS share_of_revenue_pct,
       ROUND(AVG(weekly_spend), 2)                            AS avg_weekly_spend_when_active,
       ROUND(AVG(median_gap)::numeric, 1)                     AS avg_typical_gap_days,
       ROUND(SUM(weekly_spend) * 4)                           AS monthly_revenue_at_stake
FROM status
GROUP BY customer_status
ORDER BY customer_status;


-- =====================================================================
-- Q7. "Which customer segments are the most valuable for us —
--      by income and by family type?"
-- Only 801 of 2,500 households have demographics (see 02, part F).
-- Technique: JOIN, CASE for grouping incomes, GROUP BY, RANK.
-- =====================================================================
WITH hh AS (
    SELECT b.household_key,
           SUM(b.basket_value)                    AS revenue,
           COUNT(*)                               AS baskets,
           MAX(b.week_no) - MIN(b.week_no) + 1    AS active_weeks
    FROM v_baskets b
    GROUP BY b.household_key
),
seg AS (
    SELECT hh.*,
           CASE
             WHEN d.income_desc IN ('Under 15K', '15-24K', '25-34K')        THEN '1. Under 35K'
             WHEN d.income_desc IN ('35-49K', '50-74K')                     THEN '2. 35-74K'
             WHEN d.income_desc IN ('75-99K', '100-124K', '125-149K')       THEN '3. 75-149K'
             ELSE                                                                '4. 150K+'
           END AS income_group,
           d.hh_comp_desc
    FROM hh
    JOIN hh_demographic d ON d.household_key = hh.household_key
)
SELECT income_group,
       COUNT(*)                                                 AS households,
       ROUND(AVG(revenue / active_weeks), 2)                    AS avg_weekly_spend,
       ROUND(SUM(revenue) / SUM(baskets), 2)                    AS avg_basket,
       ROUND(AVG(1.0 * baskets / active_weeks), 2)              AS visits_per_week,
       RANK() OVER (ORDER BY AVG(revenue / active_weeks) DESC)  AS value_rank
FROM seg
GROUP BY income_group
ORDER BY income_group;

-- Q7b. The same by family type.
WITH hh AS (
    SELECT household_key,
           SUM(basket_value)                  AS revenue,
           COUNT(*)                           AS baskets,
           MAX(week_no) - MIN(week_no) + 1    AS active_weeks
    FROM v_baskets
    GROUP BY household_key
)
SELECT d.hh_comp_desc                                           AS family_type,
       COUNT(*)                                                 AS households,
       ROUND(AVG(hh.revenue / hh.active_weeks), 2)              AS avg_weekly_spend,
       ROUND(SUM(hh.revenue) / SUM(hh.baskets), 2)              AS avg_basket,
       ROUND(AVG(1.0 * hh.baskets / hh.active_weeks), 2)        AS visits_per_week,
       RANK() OVER (ORDER BY AVG(hh.revenue / hh.active_weeks) DESC) AS value_rank
FROM hh
JOIN hh_demographic d ON d.household_key = hh.household_key
GROUP BY d.hh_comp_desc
ORDER BY value_rank;


-- =====================================================================
-- Q8. "How much do we depend on our best customers? What share of
--      revenue comes from the top 10% and top 20% of households?"
-- Technique: CTE, NTILE, running SUM() OVER (ORDER BY ...).
-- =====================================================================
WITH hh AS (
    SELECT household_key, SUM(basket_value) AS revenue
    FROM v_baskets
    GROUP BY household_key
),
deciles AS (
    SELECT household_key,
           revenue,
           NTILE(10) OVER (ORDER BY revenue DESC) AS decile   -- 1 = best 10%
    FROM hh
)
SELECT decile,
       COUNT(*)                                                    AS households,
       ROUND(MIN(revenue))                                         AS min_revenue,
       ROUND(AVG(revenue))                                         AS avg_revenue,
       ROUND(100.0 * SUM(revenue) / SUM(SUM(revenue)) OVER (), 1)  AS share_of_revenue_pct,
       ROUND(100.0 * SUM(SUM(revenue)) OVER (ORDER BY decile)
                   / SUM(SUM(revenue)) OVER (), 1)                 AS cumulative_share_pct,
       ROUND(100.0 * COUNT(*) FILTER (WHERE household_key IN
             (SELECT household_key FROM campaign_table)) / COUNT(*), 1)
                                                                   AS targeted_by_campaigns_pct
FROM deciles
GROUP BY decile
ORDER BY decile;
