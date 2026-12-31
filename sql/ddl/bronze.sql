-- Bronze: exact copies of the 5 source tables. Rows are only added, never changed.
--
-- _loaded_at is when our job copied the row. It is not in the source.
-- No column is NOT NULL, because bronze must accept bad rows too. Silver checks them.
-- No table is partitioned, because the jobs look up orders by order_id, not by date.

CREATE TABLE IF NOT EXISTS lakehouse.bronze.stores (
    store_id     INT,
    store_name   STRING,
    city         STRING,
    format       STRING,
    opening_date DATE,
    _loaded_at   TIMESTAMP
) USING iceberg;

CREATE TABLE IF NOT EXISTS lakehouse.bronze.products (
    product_id   INT,
    product_name STRING,
    category     STRING,
    brand        STRING,
    unit_price   DECIMAL(10,2),
    _loaded_at   TIMESTAMP
) USING iceberg;

CREATE TABLE IF NOT EXISTS lakehouse.bronze.customers (
    customer_id  INT,
    loyalty_tier STRING,
    city         STRING,
    joined_date  DATE,
    _loaded_at   TIMESTAMP
) USING iceberg;

CREATE TABLE IF NOT EXISTS lakehouse.bronze.orders (
    order_id    BIGINT,
    store_id    INT,
    customer_id INT,        -- empty for walk-in sales
    created_at  TIMESTAMP,
    updated_at  TIMESTAMP,
    _loaded_at  TIMESTAMP
) USING iceberg;

CREATE TABLE IF NOT EXISTS lakehouse.bronze.order_lines (
    order_id   BIGINT,
    line_no    INT,
    product_id INT,
    quantity   INT,
    unit_price DECIMAL(10,2),
    discount   DECIMAL(10,2),
    updated_at TIMESTAMP,   -- copied from the order, to show which version of the order this line belongs to
    _loaded_at TIMESTAMP
) USING iceberg;
