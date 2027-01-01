-- Silver orders: the latest version of each order in this run, without orders dated in the future.
-- "Latest" means loaded last, not highest updated_at. Otherwise an order wrongly dated 2066
-- would keep winning after the shop corrects it.

-- 1. Work out the changes
CREATE OR REPLACE TEMP VIEW changes AS
WITH copies AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY _loaded_at DESC) AS copy_no
    FROM lakehouse.bronze.orders
    WHERE order_id IN (SELECT order_id FROM batch_orders)
),
new_rows AS (
    SELECT order_id, store_id, customer_id, created_at AS order_ts, updated_at, _loaded_at
    FROM copies
    WHERE copy_no = 1 AND created_at <= _loaded_at
),
old_rows AS (
    SELECT order_id, store_id, customer_id, order_ts, updated_at, _loaded_at
    FROM lakehouse.silver.orders
    WHERE order_id IN (SELECT order_id FROM batch_orders)
)
SELECT *, 'save' AS _action FROM (SELECT * FROM new_rows EXCEPT SELECT * FROM old_rows)
UNION ALL
SELECT *, 'delete' AS _action
FROM old_rows o LEFT ANTI JOIN new_rows n ON o.order_id = n.order_id;

-- 2. Write them
MERGE INTO lakehouse.silver.orders t
USING changes c
ON t.order_id = c.order_id
WHEN MATCHED AND c._action = 'delete' THEN DELETE
WHEN MATCHED THEN UPDATE SET *
WHEN NOT MATCHED THEN INSERT *;
