-- Bronze products: add a row for each product that is new, or differs from its latest copy.

-- 1. Work out the changes
CREATE OR REPLACE TEMP VIEW changes AS
WITH copies AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY product_id ORDER BY _loaded_at DESC) AS copy_no
    FROM lakehouse.bronze.products
)
SELECT product_id, product_name, category, brand, unit_price FROM src_products
EXCEPT
SELECT product_id, product_name, category, brand, unit_price FROM copies WHERE copy_no = 1;

-- 2. Write them
INSERT INTO lakehouse.bronze.products
SELECT product_id, product_name, category, brand, unit_price, current_timestamp() AS _loaded_at
FROM changes;
