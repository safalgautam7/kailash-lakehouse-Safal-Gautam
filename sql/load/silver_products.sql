-- Silver products: one row per product, from its latest bronze copy.

-- 1. Work out the changes
CREATE OR REPLACE TEMP VIEW changes AS
WITH copies AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY product_id ORDER BY _loaded_at DESC) AS copy_no
    FROM lakehouse.bronze.products
)
SELECT product_id, product_name, category, brand, unit_price, _loaded_at
FROM copies WHERE copy_no = 1
EXCEPT
SELECT product_id, product_name, category, brand, unit_price, _loaded_at FROM lakehouse.silver.products;

-- 2. Write them
MERGE INTO lakehouse.silver.products t
USING changes c
ON t.product_id = c.product_id
WHEN MATCHED THEN UPDATE SET *
WHEN NOT MATCHED THEN INSERT *;
