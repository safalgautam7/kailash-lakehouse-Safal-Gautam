-- Bronze orders: add each order version that bronze does not have yet.
-- A version is (order_id, updated_at), so a corrected order is added as a new row beside the old one.

-- 1. Work out the changes
CREATE OR REPLACE TEMP VIEW changes AS
SELECT s.order_id, s.store_id, s.customer_id, s.created_at, s.updated_at
FROM src_orders s
LEFT ANTI JOIN lakehouse.bronze.orders b
  ON s.order_id = b.order_id AND s.updated_at = b.updated_at;

-- 2. Write them
INSERT INTO lakehouse.bronze.orders
SELECT order_id, store_id, customer_id, created_at, updated_at, current_timestamp() AS _loaded_at
FROM changes;
