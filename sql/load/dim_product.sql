-- dim_product: one row per version of a product, plus the Unknown row (key -1).
-- When a name, category, brand or price changes, the old row is closed and a new one is added.
-- A version is valid from valid_from up to, but not including, valid_to.

-- 1. Work out the changes
CREATE OR REPLACE TEMP VIEW changes AS
WITH changed AS (
    SELECT product_id, product_name, category, brand, unit_price FROM lakehouse.silver.products
    UNION ALL
    SELECT -1, 'Unknown', 'Unknown', 'Unknown', NULL
    EXCEPT
    SELECT product_id, product_name, category, brand, unit_price
    FROM lakehouse.retail.dim_product WHERE is_current
),
-- The current rows that are now out of date. The source does not say when a product changed,
-- so we use the time we loaded the change.
old_versions AS (
    SELECT d.*, s._loaded_at AS changed_at
    FROM lakehouse.retail.dim_product d
    JOIN changed c ON d.product_id = c.product_id
    JOIN lakehouse.silver.products s ON d.product_id = s.product_id
    WHERE d.is_current
),
last_key AS (
    SELECT greatest(max(product_key), 0) AS max_key FROM lakehouse.retail.dim_product
)
-- Close the old version
SELECT product_key, product_id, product_name, category, brand, unit_price,
       valid_from, changed_at AS valid_to, false AS is_current
FROM old_versions
UNION ALL
-- Add the new version. A product's first version starts in 2000, so old sales find it.
SELECT CASE
           WHEN c.product_id = -1 THEN -1
           ELSE k.max_key + ROW_NUMBER() OVER (PARTITION BY c.product_id = -1 ORDER BY c.product_id)
       END AS product_key,
       c.product_id, c.product_name, c.category, c.brand, c.unit_price,
       coalesce(o.changed_at, TIMESTAMP'2000-01-01 00:00:00') AS valid_from,
       CAST(NULL AS TIMESTAMP) AS valid_to, true AS is_current
FROM changed c
CROSS JOIN last_key k
LEFT JOIN old_versions o ON c.product_id = o.product_id;

-- 2. Write them
MERGE INTO lakehouse.retail.dim_product t
USING changes c
ON t.product_key = c.product_key
WHEN MATCHED THEN UPDATE SET *
WHEN NOT MATCHED THEN INSERT *;
