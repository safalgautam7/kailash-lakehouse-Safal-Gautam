-- Silver customers: one row per customer, from its latest bronze copy, with the city name tidied.

-- 1. Work out the changes
CREATE OR REPLACE TEMP VIEW changes AS
WITH copies AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY _loaded_at DESC) AS copy_no
    FROM lakehouse.bronze.customers
)
SELECT customer_id, loyalty_tier, initcap(trim(city)) AS city, joined_date, _loaded_at
FROM copies WHERE copy_no = 1
EXCEPT
SELECT customer_id, loyalty_tier, city, joined_date, _loaded_at FROM lakehouse.silver.customers;

-- 2. Write them
MERGE INTO lakehouse.silver.customers t
USING changes c
ON t.customer_id = c.customer_id
WHEN MATCHED THEN UPDATE SET *
WHEN NOT MATCHED THEN INSERT *;
