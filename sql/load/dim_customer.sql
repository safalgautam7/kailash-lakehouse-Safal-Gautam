-- dim_customer: one row per loyalty member with the latest values, plus the Unknown row (key -1)
-- for walk-in sales. A customer keeps their key for good. A new customer gets the next free number.

-- 1. Work out the changes
CREATE OR REPLACE TEMP VIEW changes AS
WITH changed AS (
    SELECT customer_id, loyalty_tier, city, joined_date FROM lakehouse.silver.customers
    UNION ALL
    SELECT -1, 'Unknown', 'Unknown', NULL
    EXCEPT
    SELECT customer_id, loyalty_tier, city, joined_date FROM lakehouse.retail.dim_customer
),
last_key AS (
    SELECT greatest(max(customer_key), 0) AS max_key FROM lakehouse.retail.dim_customer
)
SELECT CASE
           WHEN c.customer_id = -1 THEN -1
           WHEN d.customer_key IS NOT NULL THEN d.customer_key
           ELSE k.max_key + ROW_NUMBER() OVER (PARTITION BY d.customer_key IS NULL AND c.customer_id <> -1 ORDER BY c.customer_id)
       END AS customer_key,
       c.customer_id, c.loyalty_tier, c.city, c.joined_date
FROM changed c
CROSS JOIN last_key k
LEFT JOIN lakehouse.retail.dim_customer d ON c.customer_id = d.customer_id;

-- 2. Write them
MERGE INTO lakehouse.retail.dim_customer t
USING changes c
ON t.customer_id = c.customer_id
WHEN MATCHED THEN UPDATE SET *
WHEN NOT MATCHED THEN INSERT *;
