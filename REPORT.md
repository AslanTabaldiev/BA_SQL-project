# Summary Report

Results of [`sql/05_summary_report.sql`](sql/05_summary_report.sql) on the database `loyalty_journey`
(Dunnhumby "The Complete Journey": 2,500 households, 711 days, $8.06M revenue).
The appendix shows the results of the business questions from
[`sql/03_business_questions.sql`](sql/03_business_questions.sql). The full text output of every script is in [`results/`](results/).

## Part 1. KPI scorecard

| kpi | value |
|---|---:|
| KPI 1. Coupon redemption rate, % | 12.3 |
| KPI 2. Average basket, $ | 29.24 |
| KPI 3. Baskets per household per 4 weeks (weeks 98-101) | 5.65 |
| KPI 4. Dormant households, % | 11.1 |
| KPI 5. Discount rate, % | 15.0 |
| KPI 6. Revenue share of top 20% households, % | 53.0 |

## Part 2. First vs last 4-week period

| period | revenue | households | baskets_per_household | avg_basket | discount_rate_pct |
|---|---:|---:|---:|---:|---:|
| weeks 18-21 | 317876 | 1979 | 6.11 | 26.29 | 15.2 |
| weeks 98-101 | 377783 | 2005 | 5.65 | 33.35 | 14.0 |

**Reading:** revenue grew by 18.8% (317,876 → 377,783) because the average basket grew by 26.8%. The number of households is almost the same (+1.3%) and they come less often (−7.5%).

## Part 3. Campaign types

Spend change = spend of redeemers during the campaign vs the same number of days before it.

| campaign_type | campaigns | households_reached | redemption_rate_pct | redeemers_spend_change_pct |
|---|---:|---:|---:|---:|
| TypeA | 5 | 3979 | 16.0 | 8.8 |
| TypeB | 19 | 2655 | 7.9 | 1.3 |
| TypeC | 6 | 574 | 7.7 | 8.2 |

**Reading:** TypeA reaches the most households, has twice the redemption rate, and its redeemers spend 8.8% more. TypeB is 19 of the 30 campaigns but gives 7.9% redemption and almost no change in spend. TypeC has only 44 redeemers, so its +8.2% is not reliable.

## Part 4. Customer base health

Value tier by household revenue; active ≤ 28 days since last purchase, at risk 29–56, dormant > 56.

| value_tier | households | active | at_risk | dormant | revenue |
|---|---:|---:|---:|---:|---:|
| 1. Top 20% | 500 | 484 | 9 | 7 | 4274184 |
| 2. Middle 40% | 1000 | 898 | 54 | 48 | 2995894 |
| 3. Bottom 40% | 1000 | 644 | 133 | 223 | 787366 |


**Reading:** the top 20% bring 53% of revenue and almost all of them are active. Churn is concentrated in the bottom 40% (356 of 1,000 not active).

---

## Appendix. Results of the business questions

### Q1. Is the business growing? (4-week periods, weeks 18–101)

| period | revenue | households | avg_basket | change_vs_prev_pct | moving_avg_3 |
|---:|---:|---:|---:|---:|---:|
| 1 | 317876 | 1979 | 26.29 |  | 317876 |
| 2 | 332836 | 1978 | 27.29 | 4.7 | 325356 |
| 3 | 326701 | 1965 | 28.50 | -1.8 | 325805 |
| 4 | 320296 | 1972 | 27.76 | -2.0 | 326611 |
| 5 | 336068 | 1975 | 28.96 | 4.9 | 327688 |
| 6 | 346957 | 1975 | 30.16 | 3.2 | 334440 |
| 7 | 340100 | 1959 | 29.35 | -2.0 | 341042 |
| 8 | 351819 | 1941 | 29.83 | 3.4 | 346292 |
| 9 | 343875 | 1979 | 29.43 | -2.3 | 345265 |
| 10 | 346640 | 1990 | 29.30 | 0.8 | 347445 |
| 11 | 361968 | 2033 | 29.69 | 4.4 | 350828 |
| 12 | 359569 | 2002 | 29.41 | -0.7 | 356059 |
| 13 | 353015 | 2014 | 28.61 | -1.8 | 358184 |
| 14 | 353318 | 2035 | 28.91 | 0.1 | 355301 |
| 15 | 349817 | 1993 | 29.37 | -1.0 | 352050 |
| 16 | 336948 | 2002 | 28.73 | -3.7 | 346694 |
| 17 | 353744 | 2035 | 29.56 | 5.0 | 346836 |
| 18 | 360851 | 2025 | 30.62 | 2.0 | 350515 |
| 19 | 373887 | 2014 | 31.90 | 3.6 | 362827 |
| 20 | 361508 | 2024 | 31.18 | -3.3 | 365415 |
| 21 | 377783 | 2005 | 33.35 | 4.5 | 371060 |

### Q2. Which campaign type makes customers use coupons?

| campaign_type | campaigns | households_reached | reach_per_campaign | redeemed | redemption_rate_pct |
|---|---:|---:|---:|---:|---:|
| TypeA | 5 | 3979 | 795 | 635 | 16.0 |
| TypeB | 19 | 2655 | 139 | 210 | 7.9 |
| TypeC | 6 | 574 | 95 | 44 | 7.7 |

### Q2b. Every campaign

| campaign_type | campaign | days | households_reached | redemption_rate_pct |
|---|---:|---:|---:|---:|
| TypeA | 18 | 56 | 1133 | 18.9 |
| TypeA | 13 | 48 | 1077 | 18.2 |
| TypeA | 8 | 49 | 1076 | 14.7 |
| TypeA | 30 | 47 | 361 | 10.0 |
| TypeA | 26 | 41 | 332 | 9.3 |
| TypeB | 25 | 33 | 187 | 12.8 |
| TypeB | 23 | 39 | 183 | 12.6 |
| TypeB | 19 | 33 | 130 | 11.5 |
| TypeB | 9 | 33 | 176 | 11.4 |
| TypeB | 29 | 54 | 118 | 11.0 |
| TypeB | 16 | 33 | 188 | 10.1 |
| TypeB | 17 | 33 | 202 | 8.9 |
| TypeB | 10 | 33 | 123 | 8.1 |
| TypeB | 1 | 38 | 13 | 7.7 |
| TypeB | 4 | 33 | 81 | 7.4 |
| TypeB | 24 | 61 | 100 | 7.0 |
| TypeB | 12 | 33 | 170 | 6.5 |
| TypeB | 21 | 33 | 65 | 6.2 |
| TypeB | 22 | 33 | 276 | 6.2 |
| TypeB | 28 | 62 | 17 | 5.9 |
| TypeB | 5 | 35 | 166 | 4.8 |
| TypeB | 2 | 33 | 48 | 4.2 |
| TypeB | 11 | 47 | 214 | 2.8 |
| TypeB | 7 | 35 | 198 | 2.5 |
| TypeC | 3 | 57 | 12 | 16.7 |
| TypeC | 15 | 162 | 17 | 11.8 |
| TypeC | 27 | 64 | 12 | 8.3 |
| TypeC | 20 | 71 | 244 | 8.2 |
| TypeC | 14 | 66 | 224 | 8.0 |
| TypeC | 6 | 33 | 65 | 1.5 |

### Q3. Do coupon users spend more?

Not a fair comparison: campaigns go mostly to heavy shoppers. See Q3b.

| customer_group | households | revenue | avg_weekly_spend | avg_basket |
|---|---:|---:|---:|---:|
| 1. Redeemed coupons | 434 | 2871047 | 71.93 | 34.39 |
| 2. Got campaigns, never redeemed | 1150 | 4244253 | 40.24 | 27.19 |
| 3. Never got a campaign | 916 | 942144 | 11.95 | 26.22 |

### Q3b. Spend during the campaign vs the same number of days before it

| campaign_type | customer_group | spend_before | spend_during | change_pct |
|---|---|---:|---:|---:|
| TypeA | Redeemed | 364777 | 396964 | 8.8 |
| TypeA | Did not redeem | 1220700 | 1210643 | -0.8 |
| TypeB | Redeemed | 107435 | 108806 | 1.3 |
| TypeB | Did not redeem | 1011464 | 983325 | -2.8 |
| TypeC | Redeemed | 44542 | 48197 | 8.2 |
| TypeC | Did not redeem | 404516 | 405467 | 0.2 |

### Q4. Discounts by department

| department | revenue | share_of_revenue_pct | card_discount | coupon_discount | discount_rate_pct |
|---|---:|---:|---:|---:|---:|
| GROCERY | 4093811 | 51.0 | 813901 | 29257 | 17.1 |
| DRUG GM | 1055357 | 13.1 | 102174 | 7479 | 9.4 |
| PRODUCE | 557438 | 6.9 | 67493 | 520 | 10.9 |
| MEAT | 548786 | 6.8 | 175815 | 64 | 24.3 |
| KIOSK-GAS | 544222 | 6.8 | 17225 | 0 | 3.1 |
| MEAT-PCKGD | 412437 | 5.1 | 115918 | 1457 | 22.2 |
| DELI | 260866 | 3.2 | 22263 | 173 | 7.9 |
| PASTRY | 121740 | 1.5 | 15868 | 72 | 11.6 |
| MISC SALES TRAN | 119960 | 1.5 | 3036 | 0 | 2.5 |
| NUTRITION | 97669 | 1.2 | 12167 | 250 | 11.3 |
| SEAFOOD-PCKGD | 63094 | 0.8 | 20762 | 245 | 25.0 |
| FLORAL | 39653 | 0.5 | 1074 | 80 | 2.8 |
| COSMETICS | 32360 | 0.4 | 6759 | 175 | 17.6 |
| SALAD BAR | 30953 | 0.4 | 881 | 0 | 2.8 |
| SEAFOOD | 29497 | 0.4 | 6460 | 0 | 18.0 |
| SPIRITS | 21671 | 0.3 | 0 | 0 | 0.0 |

### Q5. Top 15 categories by coupon use

| department | commodity_desc | lines | coupon_lines | coupon_lines_pct |
|---|---|---:|---:|---:|
| GROCERY | SOFT DRINKS | 117209 | 1610 | 1.37 |
| GROCERY | REFRGRATD DOUGH PRODUCTS | 18913 | 1252 | 6.62 |
| GROCERY | FRZN MEAT/MEAT DINNERS | 55976 | 921 | 1.65 |
| GROCERY | FROZEN PIZZA | 43292 | 906 | 2.09 |
| GROCERY | COLD CEREAL | 37797 | 867 | 2.29 |
| GROCERY | BATH TISSUES | 14030 | 817 | 5.82 |
| GROCERY | SOUP | 45540 | 773 | 1.70 |
| GROCERY | YOGURT | 44664 | 699 | 1.57 |
| GROCERY | CHEESE | 74783 | 655 | 0.88 |
| DRUG GM | DIAPERS & DISPOSABLES | 4983 | 598 | 12.00 |
| GROCERY | BAKED BREAD/BUNS/ROLLS | 83117 | 568 | 0.68 |
| GROCERY | CONVENIENT BRKFST/WHLSM SNACKS | 22528 | 565 | 2.51 |
| GROCERY | HOUSEHOLD CLEANG NEEDS | 10426 | 519 | 4.98 |
| GROCERY | DISHWASH DETERGENTS | 6933 | 517 | 7.46 |
| GROCERY | FROZEN BREAD/DOUGH | 7907 | 515 | 6.51 |

### Q6. Active, at-risk and dormant customers

Active: bought in the last 28 days; at risk: 29–56 days; dormant: more than 56 days.

| status | households | revenue | avg_weekly_spend | avg_days_between_visits |
|---|---:|---:|---:|---:|
| 1. Active | 2026 | 7454289 | 39.87 | 13.1 |
| 2. At risk | 196 | 299861 | 17.41 | 25.7 |
| 3. Dormant | 278 | 303293 | 15.28 | 40.3 |

### Q7. Value by income group (801 households with demographics)

| income_group | households | avg_weekly_spend | avg_basket | visits_per_week |
|---|---:|---:|---:|---:|
| 1. Under 35K | 212 | 52.10 | 25.56 | 2.04 |
| 2. 35-74K | 364 | 57.09 | 31.15 | 1.84 |
| 3. 75-149K | 168 | 69.17 | 37.61 | 1.84 |
| 4. 150K+ | 57 | 94.39 | 49.38 | 1.91 |

### Q7b. Value by family type

| family_type | households | avg_weekly_spend | avg_basket |
|---|---:|---:|---:|
| 2 Adults Kids | 187 | 69.76 | 36.63 |
| 1 Adult Kids | 47 | 67.12 | 33.10 |
| 2 Adults No Kids | 255 | 62.44 | 33.78 |
| Unknown | 73 | 56.53 | 28.08 |
| Single Female | 144 | 53.09 | 27.80 |
| Single Male | 95 | 51.93 | 28.45 |

### Q8. Revenue by customer tier

| tier | households | revenue | share_of_revenue_pct | cumulative_share_pct | got_campaigns_pct |
|---|---:|---:|---:|---:|---:|
| 1. Top 10% | 250 | 2763009 | 34.3 | 34.3 | 97.2 |
| 2. Next 10% | 250 | 1511175 | 18.8 | 53.0 | 98.8 |
| 3. Next 30% | 750 | 2521564 | 31.3 | 84.3 | 91.7 |
| 4. Bottom 50% | 1250 | 1261695 | 15.7 | 100.0 | 32.5 |

