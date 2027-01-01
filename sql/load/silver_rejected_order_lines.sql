-- Silver rejected order lines: the bad lines of this run's orders, each with its reason.
-- The rules are in sql/views/batch_lines.sql. A line that is corrected later is deleted here.

-- 1. Work out the changes
CREATE OR REPLACE TEMP VIEW changes AS
WITH new_rows AS (
    SELECT order_id, line_no, reject_reason, store_id, customer_id, order_ts, product_id,
           quantity, unit_price, discount, net_amount, updated_at, _loaded_at
    FROM batch_lines
    WHERE reject_reason IS NOT NULL
),
old_rows AS (
    SELECT order_id, line_no, reject_reason, store_id, customer_id, order_ts, product_id,
           quantity, unit_price, discount, net_amount, updated_at, _loaded_at
    FROM lakehouse.silver.rejected_order_lines
    WHERE order_id IN (SELECT order_id FROM batch_orders)
)
SELECT *, 'save' AS _action FROM (SELECT * FROM new_rows EXCEPT SELECT * FROM old_rows)
UNION ALL
SELECT *, 'delete' AS _action
FROM old_rows o LEFT ANTI JOIN new_rows n ON o.order_id = n.order_id AND o.line_no = n.line_no;

-- 2. Write them
MERGE INTO lakehouse.silver.rejected_order_lines t
USING changes c
ON t.order_id = c.order_id AND t.line_no = c.line_no
WHEN MATCHED AND c._action = 'delete' THEN DELETE
WHEN MATCHED THEN UPDATE SET *
WHEN NOT MATCHED THEN INSERT *;
