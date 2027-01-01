-- Bronze order lines: add all the lines of each order version that bronze does not have yet.
-- Lines have no updated_at of their own, so each line gets its order's.
-- Lines stored twice in the source are kept twice. Silver removes the copies.

-- 1. Work out the changes
CREATE OR REPLACE TEMP VIEW changes AS
WITH lines AS (
    SELECT l.order_id, l.line_no, l.product_id, l.quantity, l.unit_price, l.discount, o.updated_at
    FROM src_order_lines l
    JOIN src_orders o ON l.order_id = o.order_id
)
SELECT s.*
FROM lines s
LEFT ANTI JOIN lakehouse.bronze.order_lines b
  ON s.order_id = b.order_id AND s.updated_at = b.updated_at;

-- 2. Write them
INSERT INTO lakehouse.bronze.order_lines
SELECT order_id, line_no, product_id, quantity, unit_price, discount, updated_at, current_timestamp() AS _loaded_at
FROM changes;
