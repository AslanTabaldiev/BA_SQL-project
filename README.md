# Loyalty Card & Coupon Analytics — Dunnhumby "The Complete Journey"

Business analytics project in SQL (PostgreSQL). I play the role of an analyst
for the loyalty marketing team of a US supermarket chain: are our campaigns
and coupons worth it, who are our valuable customers, and who are we losing?

## Data

**Dunnhumby — The Complete Journey** (real loyalty-card data):
<https://www.kaggle.com/datasets/frtgnn/dunnhumby-the-complete-journey>

2,500 households, about 2 years (711 days, 102 weeks), 2.6 million purchase
lines, 276k baskets, 582 stores, 30 marketing campaigns.

| Table | Rows | What it is |
|---|---:|---|
| `transaction_data` | 2,595,732 | one product line in one basket |
| `product` | 92,353 | product catalogue (department, commodity, brand) |
| `hh_demographic` | 801 | age, income, family type (only 32% of households) |
| `campaign_desc` | 30 | campaign type (A/B/C), start day, end day |
| `campaign_table` | 7,208 | which household received which campaign |
| `coupon` | 124,548 | which coupon is valid for which product |
| `coupon_redempt` | 2,318 | which household used which coupon, when |
| `causal_data` | 36.8M | displays / mailers (optional, not used) |

How the tables connect:

```
hh_demographic ─┐
                │ household_key
campaign_table ─┼──────────────── transaction_data ── product_id ── product
coupon_redempt ─┘                                                     │
      │ campaign                                                       │
campaign_desc ── campaign ── coupon ── product_id ─────────────────────┘
```

Things to know about the data:
- `day` and `week_no` are numbers, not dates.
- `trans_time` is HHMM (1631 = 16:31).
- `sales_value` is the money the retailer receives; `retail_disc`, `coupon_disc`,
  `coupon_match_disc` are discounts stored as **negative** numbers.
- Weeks 1–17 are a ramp-up of the panel and week 102 has only 6 days, so trends
  use weeks 18–101.

## Project files

| File | What it does |
|---|---|
| `sql/01_create_tables.sql` | creates the 8 tables (no keys on purpose) |
| `sql/01b_load_data.sql` | loads the CSV files with `\copy` |
| `sql/02_data_quality.sql` | missing values, duplicates, broken keys, strange values; creates prepared tables `sales`, `baskets`, `households`, `campaign_households`, `coupon_clean` |
| `sql/03_business_questions.sql` | 8 business questions (Q1–Q8) |
| `sql/04_kpi.sql` | 6 KPIs with definitions |
| `sql/05_summary_report.sql` | summary report: KPI scorecard, campaign scorecard, customer health |
| `REPORT.md` | **summary report with results** (output of 05 + results of Q1–Q8 as tables) |
| `results/` | full text output of scripts 02–05 |
| `MEMO.md` | memo for the manager: findings, recommendations, limits |

## How to run

Requirements: PostgreSQL 14+ (I used Postgres.app on macOS) and `psql` or pgAdmin 4.

1. Download the dataset from [Kaggle](https://www.kaggle.com/datasets/frtgnn/dunnhumby-the-complete-journey) and put the CSV files in the folder `data/`
   inside the project (`data/transaction_data.csv`, `data/product.csv`, …).

2. Create the database (in pgAdmin Query Tool or psql):

   ```sql
   CREATE DATABASE loyalty_journey;
   ```

3. From the project folder run the scripts in order:

   ```bash
   psql -d loyalty_journey -f sql/01_create_tables.sql
   psql -d loyalty_journey -f sql/01b_load_data.sql
   psql -d loyalty_journey -f sql/02_data_quality.sql
   psql -d loyalty_journey -f sql/03_business_questions.sql
   psql -d loyalty_journey -f sql/04_kpi.sql
   psql -d loyalty_journey -f sql/05_summary_report.sql
   ```

   **With pgAdmin instead of psql:** run `01_create_tables.sql` in the Query
   Tool, then import every CSV with *right click on the table → Import/Export
   Data* (Format `csv`, Options → **Header ON**). Then open `02`–`05` in the
   Query Tool and run them (F5). Script `02` must run first: it creates the
   prepared tables that `03`–`05` use.

All queries together run in under 10 seconds on a laptop.

## Business questions

Results of every question: [REPORT.md](REPORT.md).

| # | Question (as the manager asks it) | SQL techniques |
|---|---|---|
| Q1 | Is the business growing? Revenue and active customers by month vs the previous month. | CTE, GROUP BY, LAG, AVG OVER (ROWS BETWEEN) |
| Q2 | Which campaign type actually makes customers use coupons, given its reach? | GROUP BY, AVG of a 0/1 flag |
| Q3 | Do customers who use coupons spend more? Is it worth sending campaigns? | CASE, CTE, JOIN, before/during comparison |
| Q4 | How much do we give away in card and coupon discounts, and where? | GROUP BY, HAVING, SUM() OVER () |
| Q5 | Which product categories are bought with coupons the most? | SUM(CASE ...), ORDER BY, LIMIT |
| Q6 | How many customers have gone quiet and how much did they bring? | CASE, NULLIF |
| Q7 | Which segments (income, family type) are the most valuable? | CASE recoding, COALESCE |
| Q8 | How much do we depend on our best customers? | CTE, ROW_NUMBER, SUM() OVER |

## KPIs

| KPI | Definition | Value |
|---|---|---|
| 1. Coupon redemption rate | Share of "household received a campaign" cases where the household used at least one coupon of that campaign. Shows if our offers are attractive. | 12.3% |
| 2. Average basket | Revenue / number of baskets. How much a customer spends per trip. | $29.24 (weeks 18–21: $26.29 → weeks 98–101: $33.35) |
| 3. Purchase frequency | Baskets per active household per 4 weeks. How often customers come back. | 6.11 → 5.65 |
| 4. Dormant share | Share of households with no purchase in the last 8 weeks. Early churn signal. | 11.1% |
| 5. Discount rate | Card + coupon discounts / full shelf price. What the programme costs in price. | 15.0% |
| 6. Top-20% revenue share | Revenue share of the best 20% of households. How concentrated revenue is. | 53.0% |

## Data quality summary (script 02)

- No NULLs in key columns of any table.
- **Duplicates:** none in transactions, products, households, campaigns or
  redemptions; **5,164 duplicate rows in `coupon`** — removed in the table `coupon_clean`.
- **Orphan keys:** none (every transaction has a product, every redemption has
  a campaign and a targeted household, all redemptions are inside campaign dates).
- **Strange values:** 18,879 lines with `sales_value = 0` and 14,466 with
  `quantity = 0` (returns/voids) — excluded in the table `sales` (0.7% of lines).
  Fuel (KIOSK-GAS) has huge `quantity` values, so the analysis uses money, not quantity.
- Demographics exist only for 801 of 2,500 households (32%); Q7 is based on them only.
