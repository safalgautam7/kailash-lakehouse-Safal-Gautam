-- Bronze customers: add a row for each customer that is new, or differs from its latest copy.

-- 1. Work out the changes
CREATE OR REPLACE TEMP VIEW changes AS
WITH copies AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY _loaded_at DESC) AS copy_no
    FROM lakehouse.bronze.customers
)
SELECT customer_id, loyalty_tier, city, joined_date FROM src_customers
EXCEPT
SELECT customer_id, loyalty_tier, city, joined_date FROM copies WHERE copy_no = 1;

-- 2. Write them
INSERT INTO lakehouse.bronze.customers
SELECT customer_id, loyalty_tier, city, joined_date, current_timestamp() AS _loaded_at
FROM changes;
