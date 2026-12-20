-- =====================================================================
-- 01b_load_data.sql
-- Loads the CSV files with psql \copy. Run from the project folder:
--     psql -d loyalty_journey -f sql/01b_load_data.sql
-- The CSV files must be in the folder data/ (see README).
-- (Alternative: pgAdmin -> table -> Import/Export, Format csv, Header ON.)
-- =====================================================================

\copy hh_demographic   FROM 'data/hh_demographic.csv'   WITH (FORMAT csv, HEADER true)
\copy product          FROM 'data/product.csv'          WITH (FORMAT csv, HEADER true)
\copy transaction_data FROM 'data/transaction_data.csv' WITH (FORMAT csv, HEADER true)
\copy campaign_desc    FROM 'data/campaign_desc.csv'    WITH (FORMAT csv, HEADER true)
\copy campaign_table   FROM 'data/campaign_table.csv'   WITH (FORMAT csv, HEADER true)
\copy coupon           FROM 'data/coupon.csv'           WITH (FORMAT csv, HEADER true)
\copy coupon_redempt   FROM 'data/coupon_redempt.csv'   WITH (FORMAT csv, HEADER true)
-- Optional, large (≈700 MB):
-- \copy causal_data   FROM 'data/causal_data.csv'      WITH (FORMAT csv, HEADER true)

SELECT 'transaction_data' AS table_name, COUNT(*) AS row_count FROM transaction_data
UNION ALL SELECT 'product',        COUNT(*) FROM product
UNION ALL SELECT 'hh_demographic', COUNT(*) FROM hh_demographic
UNION ALL SELECT 'campaign_desc',  COUNT(*) FROM campaign_desc
UNION ALL SELECT 'campaign_table', COUNT(*) FROM campaign_table
UNION ALL SELECT 'coupon',         COUNT(*) FROM coupon
UNION ALL SELECT 'coupon_redempt', COUNT(*) FROM coupon_redempt;
