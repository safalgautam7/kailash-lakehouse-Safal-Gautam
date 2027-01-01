-- Silver stores: one row per store, from its latest bronze copy, with the city name tidied.

-- 1. Work out the changes
CREATE OR REPLACE TEMP VIEW changes AS
WITH copies AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY store_id ORDER BY _loaded_at DESC) AS copy_no
    FROM lakehouse.bronze.stores
)
SELECT store_id, store_name, initcap(trim(city)) AS city, format, opening_date, _loaded_at
FROM copies WHERE copy_no = 1
EXCEPT
SELECT store_id, store_name, city, format, opening_date, _loaded_at FROM lakehouse.silver.stores;

-- 2. Write them
MERGE INTO lakehouse.silver.stores t
USING changes c
ON t.store_id = c.store_id
WHEN MATCHED THEN UPDATE SET *
WHEN NOT MATCHED THEN INSERT *;
