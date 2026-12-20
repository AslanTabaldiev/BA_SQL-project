-- =====================================================================
-- 05_summary_report.sql
-- One-page summary report for the manager, built only with SQL.
-- Part 1: KPI scorecard (one table, first vs last 4-week period)
-- Part 2: campaign type scorecard
-- Part 3: customer base health
-- Needs the views from 02_data_quality.sql.
-- =====================================================================


-- ---------------------------------------------------------------------
-- Part 1. KPI scorecard
-- "first" = weeks 18-21, "last" = weeks 98-101 (both 4 weeks long).
-- ---------------------------------------------------------------------
WITH p AS (                                   -- the two 4-week periods
    SELECT CASE WHEN week_no BETWEEN 18 AND 21 THEN 'first'
                WHEN week_no BETWEEN 98 AND 101 THEN 'last' END AS period,
           basket_id, household_key, basket_value,
           card_discount, coupon_discount
    FROM v_baskets
    WHERE week_no BETWEEN 18 AND 21 OR week_no BETWEEN 98 AND 101
),
p_kpi AS (
    SELECT period,
           SUM(basket_value)                                     AS revenue,
           COUNT(DISTINCT household_key)                         AS households,
           SUM(basket_value) / COUNT(*)                          AS avg_basket,
           1.0 * COUNT(*) / COUNT(DISTINCT household_key)        AS frequency,
           100.0 * -SUM(card_discount + coupon_discount)
                 / (SUM(basket_value) - SUM(card_discount + coupon_discount)) AS discount_rate
    FROM p
    GROUP BY period
),
redemption AS (
    SELECT 100.0 * COUNT(r.household_key) / COUNT(*) AS rate
    FROM campaign_table c
    LEFT JOIN (SELECT DISTINCT household_key, campaign FROM coupon_redempt) r
           ON r.household_key = c.household_key AND r.campaign = c.campaign
),
last_visit AS (
    SELECT household_key, MAX(day) AS last_day, SUM(basket_value) AS revenue
    FROM v_baskets
    GROUP BY household_key
),
dormant AS (
    SELECT 100.0 * COUNT(*) FILTER (WHERE 711 - last_day > 56) / COUNT(*) AS share
    FROM last_visit
),
top20 AS (
    SELECT 100.0 * SUM(revenue) FILTER (WHERE q = 1) / SUM(revenue) AS share
    FROM (SELECT revenue, NTILE(5) OVER (ORDER BY revenue DESC) AS q
          FROM last_visit) x
),
f AS (SELECT * FROM p_kpi WHERE period = 'first'),
l AS (SELECT * FROM p_kpi WHERE period = 'last')
SELECT kpi, first_period, last_period, change, comment
FROM (
    SELECT 1 AS n, 'Revenue per 4 weeks, $' AS kpi,
           ROUND(f.revenue)::text AS first_period, ROUND(l.revenue)::text AS last_period,
           ROUND(100 * (l.revenue / f.revenue - 1), 1) || '%' AS change,
           'Revenue is growing' AS comment
    FROM f, l
    UNION ALL
    SELECT 2, 'Active households',
           f.households::text, l.households::text,
           ROUND(100.0 * l.households / f.households - 100, 1) || '%',
           'Customer base is almost flat'
    FROM f, l
    UNION ALL
    SELECT 3, 'KPI 2. Average basket, $',
           ROUND(f.avg_basket, 2)::text, ROUND(l.avg_basket, 2)::text,
           ROUND(100 * (l.avg_basket / f.avg_basket - 1), 1) || '%',
           'Growth comes from bigger baskets'
    FROM f, l
    UNION ALL
    SELECT 4, 'KPI 3. Baskets per household per 4 weeks',
           ROUND(f.frequency, 2)::text, ROUND(l.frequency, 2)::text,
           ROUND(100 * (l.frequency / f.frequency - 1), 1) || '%',
           'Customers come a bit less often'
    FROM f, l
    UNION ALL
    SELECT 5, 'KPI 5. Discount rate, %',
           ROUND(f.discount_rate, 1)::text, ROUND(l.discount_rate, 1)::text,
           ROUND(l.discount_rate - f.discount_rate, 1) || ' pp',
           'Share of shelf price given away'
    FROM f, l
    UNION ALL
    SELECT 6, 'KPI 1. Coupon redemption rate, %',
           '-', ROUND(rate, 1)::text, '-',
           'All 30 campaigns, household-campaign level'
    FROM redemption
    UNION ALL
    SELECT 7, 'KPI 4. Dormant households (no purchase 8+ weeks), %',
           '-', ROUND(share, 1)::text, '-',
           'Status at the end of the data'
    FROM dormant
    UNION ALL
    SELECT 8, 'KPI 6. Revenue share of top 20% households, %',
           '-', ROUND(share, 1)::text, '-',
           'Whole period'
    FROM top20
) report
ORDER BY n;


-- ---------------------------------------------------------------------
-- Part 2. Campaign type scorecard
-- reach, redemption rate, and change of weekly spend of redeemers
-- (during the campaign vs the same number of days before it).
-- ---------------------------------------------------------------------
WITH targeted AS (
    SELECT ct.household_key, d.campaign, d.description,
           d.start_day, d.end_day, d.end_day - d.start_day + 1 AS days,
           EXISTS (SELECT 1 FROM coupon_redempt r
                   WHERE r.campaign = d.campaign
                     AND r.household_key = ct.household_key) AS redeemed
    FROM campaign_table ct
    JOIN campaign_desc d ON d.campaign = ct.campaign
),
spend AS (
    SELECT t.description, t.campaign, t.household_key, t.redeemed, t.days,
           COALESCE(SUM(b.basket_value) FILTER (
               WHERE b.day BETWEEN t.start_day - t.days AND t.start_day - 1), 0) AS before_,
           COALESCE(SUM(b.basket_value) FILTER (
               WHERE b.day BETWEEN t.start_day AND t.end_day), 0)              AS during_
    FROM targeted t
    LEFT JOIN v_baskets b ON b.household_key = t.household_key
                         AND b.day BETWEEN t.start_day - t.days AND t.end_day
    GROUP BY t.description, t.campaign, t.household_key, t.redeemed, t.days
)
SELECT description                                                  AS campaign_type,
       COUNT(DISTINCT campaign)                                     AS campaigns,
       COUNT(*)                                                     AS households_reached,
       ROUND(100.0 * COUNT(*) FILTER (WHERE redeemed) / COUNT(*), 1) AS redemption_rate_pct,
       ROUND(SUM(before_) / SUM(days) * 7, 2)                       AS weekly_spend_before_all,
       ROUND(100.0 * (SUM(during_) FILTER (WHERE redeemed)
                    - SUM(before_) FILTER (WHERE redeemed))
                   / SUM(before_) FILTER (WHERE redeemed), 1)       AS redeemers_spend_change_pct,
       ROUND(100.0 * (SUM(during_) FILTER (WHERE NOT redeemed)
                    - SUM(before_) FILTER (WHERE NOT redeemed))
                   / SUM(before_) FILTER (WHERE NOT redeemed), 1)   AS others_spend_change_pct
FROM spend
GROUP BY description
ORDER BY redemption_rate_pct DESC;


-- ---------------------------------------------------------------------
-- Part 3. Customer base health: value tier x activity status
-- Value tier from revenue rank (NTILE), status from days since last visit.
-- ---------------------------------------------------------------------
WITH hh AS (
    SELECT household_key,
           SUM(basket_value)                                    AS revenue,
           711 - MAX(day)                                       AS days_since_last,
           NTILE(5) OVER (ORDER BY SUM(basket_value) DESC)      AS quintile
    FROM v_baskets
    GROUP BY household_key
)
SELECT CASE WHEN quintile = 1 THEN '1. Top 20%'
            WHEN quintile IN (2, 3) THEN '2. Middle 40%'
            ELSE '3. Bottom 40%' END                             AS value_tier,
       COUNT(*)                                                  AS households,
       COUNT(*) FILTER (WHERE days_since_last <= 28)             AS active,
       COUNT(*) FILTER (WHERE days_since_last BETWEEN 29 AND 56) AS at_risk,
       COUNT(*) FILTER (WHERE days_since_last > 56)              AS dormant,
       ROUND(100.0 * COUNT(*) FILTER (WHERE days_since_last > 28)
                   / COUNT(*), 1)                                AS not_active_pct,
       ROUND(SUM(revenue))                                       AS revenue
FROM hh
GROUP BY 1
ORDER BY 1;
