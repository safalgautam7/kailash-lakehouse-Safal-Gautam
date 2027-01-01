-- Every order line of this run once, with its net amount and the reason it is rejected, if any.
-- silver_order_lines.sql and silver_rejected_order_lines.sql both read this view,
-- so the rules are written only here. Run it after silver_orders.sql.

CREATE OR REPLACE TEMP VIEW batch_lines AS
WITH order_copies AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY _loaded_at DESC) AS copy_no
    FROM lakehouse.bronze.orders
    WHERE order_id IN (SELECT order_id FROM batch_orders)
),
-- The lines of each order's latest version. A line stored twice gets line_copy 1 and 2.
line_copies AS (
    SELECT l.*, o.store_id, o.customer_id, o.created_at AS order_ts,
           ROW_NUMBER() OVER (PARTITION BY l.order_id, l.line_no ORDER BY l._loaded_at DESC) AS line_copy
    FROM lakehouse.bronze.order_lines l
    JOIN order_copies o ON l.order_id = o.order_id AND l.updated_at = o.updated_at
    WHERE o.copy_no = 1
)
SELECT l.order_id, l.line_no, l.store_id, l.customer_id, l.order_ts, l.product_id,
       l.quantity, l.unit_price, l.discount,
       CAST(l.quantity * l.unit_price - l.discount AS DECIMAL(12,2)) AS net_amount,
       l.updated_at, l._loaded_at,
       CASE
           WHEN s.order_id IS NULL THEN 'future_date'   -- silver_orders.sql left the order out
           WHEN l.quantity < 0 THEN 'negative_quantity'
       END AS reject_reason
FROM line_copies l
LEFT JOIN lakehouse.silver.orders s ON l.order_id = s.order_id
WHERE l.line_copy = 1;
