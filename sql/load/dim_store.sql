-- dim_store: one row per store with its latest values, plus the Unknown row (key -1).
-- A store keeps its key for good. A new store gets the next free number.

-- 1. Work out the changes
CREATE OR REPLACE TEMP VIEW changes AS
WITH changed AS (
    SELECT store_id, store_name, city, format FROM lakehouse.silver.stores
    UNION ALL
    SELECT -1, 'Unknown', 'Unknown', 'Unknown'
    EXCEPT
    SELECT store_id, store_name, city, format FROM lakehouse.retail.dim_store
),
last_key AS (
    SELECT greatest(max(store_key), 0) AS max_key FROM lakehouse.retail.dim_store
)
SELECT CASE
           WHEN c.store_id = -1 THEN -1
           WHEN d.store_key IS NOT NULL THEN d.store_key
           ELSE k.max_key + ROW_NUMBER() OVER (PARTITION BY d.store_key IS NULL AND c.store_id <> -1 ORDER BY c.store_id)
       END AS store_key,
       c.store_id, c.store_name, c.city, c.format
FROM changed c
CROSS JOIN last_key k
LEFT JOIN lakehouse.retail.dim_store d ON c.store_id = d.store_id;

-- 2. Write them
MERGE INTO lakehouse.retail.dim_store t
USING changes c
ON t.store_id = c.store_id
WHEN MATCHED THEN UPDATE SET *
WHEN NOT MATCHED THEN INSERT *;
