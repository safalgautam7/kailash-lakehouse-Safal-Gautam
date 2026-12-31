-- Bronze stores: add a row for each store that is new, or differs from its latest copy.

-- 1. Work out the changes
CREATE OR REPLACE TEMP VIEW changes AS
WITH copies AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY store_id ORDER BY _loaded_at DESC) AS copy_no
    FROM lakehouse.bronze.stores
)
SELECT store_id, store_name, city, format, opening_date FROM src_stores
EXCEPT
SELECT store_id, store_name, city, format, opening_date FROM copies WHERE copy_no = 1;

-- 2. Write them
INSERT INTO lakehouse.bronze.stores
SELECT store_id, store_name, city, format, opening_date, current_timestamp() AS _loaded_at
FROM changes;
