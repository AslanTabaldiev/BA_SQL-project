# Summary Report

Results of [`sql/05_summary_report.sql`](sql/05_summary_report.sql) on the database `loyalty_journey`
(Dunnhumby "The Complete Journey": 2,500 households, 711 days, $8.06M revenue).
The appendix shows the results of the business questions from
[`sql/03_business_questions.sql`](sql/03_business_questions.sql). The full text output of every script is in [`results/`](results/).

## Part 1. KPI scorecard

"First period" = weeks 18–21, "last period" = weeks 98–101 (both 4 weeks long).

| kpi | first_period | last_period | change | comment |
|---|---:|---:|---:|---|
| Revenue per 4 weeks, $ | 317876 | 377783 | 18.8% | Revenue is growing |
| Active households | 1979 | 2005 | 1.3% | Customer base is almost flat |
| KPI 2. Average basket, $ | 26.29 | 33.35 | 26.8% | Growth comes from bigger baskets |
| KPI 3. Baskets per household per 4 weeks | 6.11 | 5.65 | -7.5% | Customers come a bit less often |
| KPI 5. Discount rate, % | 15.2 | 14.0 | -1.2 pp | Share of shelf price given away |
| KPI 1. Coupon redemption rate, % | - | 12.3 | - | All 30 campaigns, household-campaign level |
| KPI 4. Dormant households (no purchase 8+ weeks), % | - | 11.1 | - | Status at the end of the data |
| KPI 6. Revenue share of top 20% households, % | - | 53.0 | - | Whole period |

**Reading:** revenue grew by 18.8% because the average basket grew (+26.8%). The number of customers is almost the same and they come less often (−7.5%).

## Part 2. Campaign type scorecard

Spend change = weekly spend during the campaign vs the same number of days before it.

| campaign_type | campaigns | households_reached | redemption_rate_pct | weekly_spend_before_all | redeemers_spend_change_pct | others_spend_change_pct |
|---|---:|---:|---:|---:|---:|---:|
| TypeA | 5 | 3979 | 16.0 | 55.93 | 8.8 | -0.8 |
| TypeB | 19 | 2655 | 7.9 | 79.70 | 1.3 | -2.8 |
| TypeC | 6 | 574 | 7.7 | 81.73 | 8.2 | 0.2 |

**Reading:** TypeA reaches the most households, has twice the redemption rate, and its redeemers spend 8.8% more. TypeB is 19 of the 30 campaigns but gives 7.9% redemption and almost no change in spend. TypeB and TypeC go to customers who already spend about $80 a week.

## Part 3. Customer base health

Value tier from household revenue (NTILE); active ≤ 28 days since last purchase, at risk 29–56, dormant > 56.

| value_tier | households | active | at_risk | dormant | not_active_pct | revenue |
|---|---:|---:|---:|---:|---:|---:|
| 1. Top 20% | 500 | 484 | 9 | 7 | 3.2 | 4274184 |
| 2. Middle 40% | 1000 | 898 | 54 | 48 | 10.2 | 2995894 |
| 3. Bottom 40% | 1000 | 644 | 133 | 223 | 35.6 | 787366 |


**Reading:** the top 20% bring 53% of revenue and almost all of them are active. Churn is concentrated in the bottom 40% (35.6% not active).

---

## Appendix. Results of the business questions

### Q1. Is the business growing? (4-week periods, weeks 18–101)

| period_no | weeks | revenue | active_households | avg_basket | revenue_change_pct | households_change | revenue_3m_avg |
|---:|---|---:|---:|---:|---:|---:|---:|
| 1 | 18-21 | 317876 | 1979 | 26.29 |  |  | 317876 |
| 2 | 22-25 | 332836 | 1978 | 27.29 | 4.7 | -1 | 325356 |
| 3 | 26-29 | 326701 | 1965 | 28.50 | -1.8 | -13 | 325805 |
| 4 | 30-33 | 320296 | 1972 | 27.76 | -2.0 | 7 | 326611 |
| 5 | 34-37 | 336068 | 1975 | 28.96 | 4.9 | 3 | 327688 |
| 6 | 38-41 | 346957 | 1975 | 30.16 | 3.2 | 0 | 334440 |
| 7 | 42-45 | 340100 | 1959 | 29.35 | -2.0 | -16 | 341042 |
| 8 | 46-49 | 351819 | 1941 | 29.83 | 3.4 | -18 | 346292 |
| 9 | 50-53 | 343875 | 1979 | 29.43 | -2.3 | 38 | 345265 |
| 10 | 54-57 | 346640 | 1990 | 29.30 | 0.8 | 11 | 347445 |
| 11 | 58-61 | 361968 | 2033 | 29.69 | 4.4 | 43 | 350828 |
| 12 | 62-65 | 359569 | 2002 | 29.41 | -0.7 | -31 | 356059 |
| 13 | 66-69 | 353015 | 2014 | 28.61 | -1.8 | 12 | 358184 |
| 14 | 70-73 | 353318 | 2035 | 28.91 | 0.1 | 21 | 355301 |
| 15 | 74-77 | 349817 | 1993 | 29.37 | -1.0 | -42 | 352050 |
| 16 | 78-81 | 336948 | 2002 | 28.73 | -3.7 | 9 | 346694 |
| 17 | 82-85 | 353744 | 2035 | 29.56 | 5.0 | 33 | 346836 |
| 18 | 86-89 | 360851 | 2025 | 30.62 | 2.0 | -10 | 350515 |
| 19 | 90-93 | 373887 | 2014 | 31.90 | 3.6 | -11 | 362827 |
| 20 | 94-97 | 361508 | 2024 | 31.18 | -3.3 | 10 | 365415 |
| 21 | 98-101 | 377783 | 2005 | 33.35 | 4.5 | -19 | 371060 |

### Q2. Which campaign type makes customers use coupons?

| campaign_type | campaigns | avg_days | targeted_hh | avg_reach_per_campaign | redeeming_hh | redemption_rate_pct | redemptions | coupons_per_redeemer | avg_products_on_coupon |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| TypeA | 5 | 48 | 3979 | 796 | 635 | 16.0 | 1791 | 2.82 | 18982 |
| TypeB | 19 | 39 | 2655 | 140 | 210 | 7.9 | 454 | 2.16 | 667 |
| TypeC | 6 | 76 | 574 | 96 | 44 | 7.7 | 73 | 1.66 | 422 |

### Q2b. Every campaign, ranked inside its type

| campaign_type | campaign | days | targeted_hh | redeeming_hh | redemption_rate_pct | rank_in_type | type_avg_rate_pct |
|---|---:|---:|---:|---:|---:|---:|---:|
| TypeA | 18 | 56 | 1133 | 214 | 18.9 | 1 | 14.2 |
| TypeA | 13 | 48 | 1077 | 196 | 18.2 | 2 | 14.2 |
| TypeA | 8 | 49 | 1076 | 158 | 14.7 | 3 | 14.2 |
| TypeA | 30 | 47 | 361 | 36 | 10.0 | 4 | 14.2 |
| TypeA | 26 | 41 | 332 | 31 | 9.3 | 5 | 14.2 |
| TypeB | 25 | 33 | 187 | 24 | 12.8 | 1 | 7.8 |
| TypeB | 23 | 39 | 183 | 23 | 12.6 | 2 | 7.8 |
| TypeB | 19 | 33 | 130 | 15 | 11.5 | 3 | 7.8 |
| TypeB | 9 | 33 | 176 | 20 | 11.4 | 4 | 7.8 |
| TypeB | 29 | 54 | 118 | 13 | 11.0 | 5 | 7.8 |
| TypeB | 16 | 33 | 188 | 19 | 10.1 | 6 | 7.8 |
| TypeB | 17 | 33 | 202 | 18 | 8.9 | 7 | 7.8 |
| TypeB | 10 | 33 | 123 | 10 | 8.1 | 8 | 7.8 |
| TypeB | 1 | 38 | 13 | 1 | 7.7 | 9 | 7.8 |
| TypeB | 4 | 33 | 81 | 6 | 7.4 | 10 | 7.8 |
| TypeB | 24 | 61 | 100 | 7 | 7.0 | 11 | 7.8 |
| TypeB | 12 | 33 | 170 | 11 | 6.5 | 12 | 7.8 |
| TypeB | 22 | 33 | 276 | 17 | 6.2 | 13 | 7.8 |
| TypeB | 21 | 33 | 65 | 4 | 6.2 | 14 | 7.8 |
| TypeB | 28 | 62 | 17 | 1 | 5.9 | 15 | 7.8 |
| TypeB | 5 | 35 | 166 | 8 | 4.8 | 16 | 7.8 |
| TypeB | 2 | 33 | 48 | 2 | 4.2 | 17 | 7.8 |
| TypeB | 11 | 47 | 214 | 6 | 2.8 | 18 | 7.8 |
| TypeB | 7 | 35 | 198 | 5 | 2.5 | 19 | 7.8 |
| TypeC | 3 | 57 | 12 | 2 | 16.7 | 1 | 9.1 |
| TypeC | 15 | 162 | 17 | 2 | 11.8 | 2 | 9.1 |
| TypeC | 27 | 64 | 12 | 1 | 8.3 | 3 | 9.1 |
| TypeC | 20 | 71 | 244 | 20 | 8.2 | 4 | 9.1 |
| TypeC | 14 | 66 | 224 | 18 | 8.0 | 5 | 9.1 |
| TypeC | 6 | 33 | 65 | 1 | 1.5 | 6 | 9.1 |

### Q3. Do coupon users spend more?

Not a fair comparison: campaigns go mostly to heavy shoppers. See Q3b.

| customer_group | households | share_of_hh_pct | share_of_revenue_pct | avg_weekly_spend | avg_visits_per_week | avg_basket |
|---|---:|---:|---:|---:|---:|---:|
| 1. Targeted & redeemed | 434 | 17.4 | 35.6 | 71.93 | 2.09 | 34.39 |
| 2. Targeted, never redeemed | 1150 | 46.0 | 52.7 | 40.24 | 1.48 | 27.19 |
| 3. Never targeted | 916 | 36.6 | 11.7 | 11.95 | 0.45 | 26.22 |

### Q3b. Weekly spend during the campaign vs the same number of days before it

| campaign_type | customer_group | household_campaigns | weekly_spend_before | weekly_spend_during | change_pct |
|---|---|---:|---:|---:|---:|
| TypeA | Redeemed | 635 | 79.55 | 86.57 | 8.8 |
| TypeA | Did not redeem | 3344 | 51.37 | 50.94 | -0.8 |
| TypeB | Redeemed | 210 | 97.91 | 99.16 | 1.3 |
| TypeB | Did not redeem | 2445 | 78.16 | 75.98 | -2.8 |
| TypeC | Redeemed | 44 | 99.20 | 107.34 | 8.2 |
| TypeC | Did not redeem | 530 | 80.18 | 80.37 | 0.2 |

### Q4. Discounts by department

| department | revenue | share_of_revenue_pct | card_discount | coupon_discount | discount_rate_pct | lines_on_card_promo_pct |
|---|---:|---:|---:|---:|---:|---:|
| GROCERY | 4093811 | 51.0 | 813901 | 29257 | 17.1 | 57.7 |
| DRUG GM | 1055357 | 13.1 | 102174 | 7479 | 9.4 | 29.9 |
| PRODUCE | 557438 | 6.9 | 67493 | 520 | 10.9 | 24.0 |
| MEAT | 548786 | 6.8 | 175815 | 64 | 24.3 | 53.8 |
| KIOSK-GAS | 544222 | 6.8 | 17225 | 0 | 3.1 | 91.9 |
| MEAT-PCKGD | 412437 | 5.1 | 115918 | 1457 | 22.2 | 62.7 |
| DELI | 260866 | 3.2 | 22263 | 173 | 7.9 | 42.1 |
| PASTRY | 121740 | 1.5 | 15868 | 72 | 11.6 | 33.4 |
| MISC SALES TRAN | 119960 | 1.5 | 3036 | 0 | 2.5 | 48.1 |
| NUTRITION | 97669 | 1.2 | 12167 | 250 | 11.3 | 44.7 |
| SEAFOOD-PCKGD | 63094 | 0.8 | 20762 | 245 | 25.0 | 64.8 |
| FLORAL | 39653 | 0.5 | 1074 | 80 | 2.8 | 6.3 |
| COSMETICS | 32360 | 0.4 | 6759 | 175 | 17.6 | 38.7 |
| SALAD BAR | 30953 | 0.4 | 881 | 0 | 2.8 | 11.6 |
| SEAFOOD | 29497 | 0.4 | 6460 | 0 | 18.0 | 41.6 |
| SPIRITS | 21671 | 0.3 | 0 | 0 | 0.0 | 0.0 |

### Q5. Top 15 categories by coupon use

| rank_by_coupon_use | department | commodity_desc | coupon_lines | coupon_lines_pct | share_of_all_coupon_use_pct | revenue | coupon_discount |
|---:|---|---|---:|---:|---:|---:|---:|
| 1 | GROCERY | SOFT DRINKS | 1610 | 1.37 | 5.1 | 327645 | 3747 |
| 2 | GROCERY | REFRGRATD DOUGH PRODUCTS | 1252 | 6.62 | 4.0 | 43477 | 1262 |
| 3 | GROCERY | FRZN MEAT/MEAT DINNERS | 921 | 1.65 | 2.9 | 160517 | 1048 |
| 4 | GROCERY | FROZEN PIZZA | 906 | 2.09 | 2.9 | 146037 | 1062 |
| 5 | GROCERY | COLD CEREAL | 867 | 2.29 | 2.8 | 111702 | 932 |
| 6 | GROCERY | BATH TISSUES | 817 | 5.82 | 2.6 | 60620 | 835 |
| 7 | GROCERY | SOUP | 773 | 1.70 | 2.5 | 86240 | 801 |
| 8 | GROCERY | YOGURT | 699 | 1.57 | 2.2 | 59341 | 763 |
| 9 | GROCERY | CHEESE | 655 | 0.88 | 2.1 | 189528 | 625 |
| 10 | DRUG GM | DIAPERS & DISPOSABLES | 598 | 12.00 | 1.9 | 59664 | 1026 |
| 11 | GROCERY | BAKED BREAD/BUNS/ROLLS | 568 | 0.68 | 1.8 | 145931 | 592 |
| 12 | GROCERY | CONVENIENT BRKFST/WHLSM SNACKS | 565 | 2.51 | 1.8 | 55069 | 653 |
| 13 | GROCERY | HOUSEHOLD CLEANG NEEDS | 519 | 4.98 | 1.7 | 39365 | 695 |
| 14 | GROCERY | DISHWASH DETERGENTS | 517 | 7.46 | 1.6 | 18892 | 463 |
| 15 | GROCERY | FROZEN BREAD/DOUGH | 515 | 6.51 | 1.6 | 19355 | 537 |

### Q6. Active, at-risk and dormant customers

Active: bought in the last 28 days; at risk: 29–56 days; dormant: more than 56 days.

| customer_status | households | share_of_hh_pct | lifetime_revenue | share_of_revenue_pct | avg_weekly_spend_when_active | avg_typical_gap_days | monthly_revenue_at_stake |
|---|---:|---:|---:|---:|---:|---:|---:|
| 1. Active | 2026 | 81.0 | 7454289 | 92.5 | 39.87 | 8.2 | 323114 |
| 2. At risk | 196 | 7.8 | 299861 | 3.7 | 17.41 | 14.5 | 13652 |
| 3. Dormant | 278 | 11.1 | 303293 | 3.8 | 15.28 | 27.4 | 16995 |

### Q7. Value by income group (801 households with demographics)

| income_group | households | avg_weekly_spend | avg_basket | visits_per_week | value_rank |
|---|---:|---:|---:|---:|---:|
| 1. Under 35K | 212 | 52.10 | 25.56 | 2.04 | 4 |
| 2. 35-74K | 364 | 57.09 | 31.15 | 1.84 | 3 |
| 3. 75-149K | 168 | 69.17 | 37.61 | 1.84 | 2 |
| 4. 150K+ | 57 | 94.39 | 49.38 | 1.91 | 1 |

### Q7b. Value by family type

| family_type | households | avg_weekly_spend | avg_basket | visits_per_week | value_rank |
|---|---:|---:|---:|---:|---:|
| 2 Adults Kids | 187 | 69.76 | 36.63 | 1.90 | 1 |
| 1 Adult Kids | 47 | 67.12 | 33.10 | 2.04 | 2 |
| 2 Adults No Kids | 255 | 62.44 | 33.78 | 1.85 | 3 |
| Unknown | 73 | 56.53 | 28.08 | 2.00 | 4 |
| Single Female | 144 | 53.09 | 27.80 | 1.90 | 5 |
| Single Male | 95 | 51.93 | 28.45 | 1.84 | 6 |

### Q8. Revenue by decile of households (1 = best 10%)

| decile | households | min_revenue | avg_revenue | share_of_revenue_pct | cumulative_share_pct | targeted_by_campaigns_pct |
|---:|---:|---:|---:|---:|---:|---:|
| 1 | 250 | 7457 | 11052 | 34.3 | 34.3 | 97.2 |
| 2 | 250 | 5090 | 6045 | 18.8 | 53.0 | 98.8 |
| 3 | 250 | 3773 | 4411 | 13.7 | 66.7 | 97.6 |
| 4 | 250 | 2767 | 3217 | 10.0 | 76.7 | 94.0 |
| 5 | 250 | 2159 | 2458 | 7.6 | 84.3 | 83.6 |
| 6 | 250 | 1635 | 1897 | 5.9 | 90.2 | 70.0 |
| 7 | 250 | 1167 | 1388 | 4.3 | 94.5 | 54.4 |
| 8 | 250 | 761 | 965 | 3.0 | 97.5 | 24.0 |
| 9 | 250 | 390 | 571 | 1.8 | 99.3 | 12.8 |
| 10 | 250 | 8 | 225 | 0.7 | 100.0 | 1.2 |

