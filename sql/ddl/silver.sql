-- Silver: the newest version of each row, cleaned. One good row per key.
-- Order lines that break a business rule go to rejected_order_lines, with the reason.
--
-- NOT NULL is a safety check. If a value we need is missing, the load fails instead of saving it.
-- _loaded_at comes from bronze: when the version we kept was copied from the source.

CREATE TABLE IF NOT EXISTS lakehouse.silver.stores (
    store_id     INT NOT NULL,
    store_name   STRING NOT NULL,
    city         STRING,
    format       STRING,
    opening_date DATE,
    _loaded_at   TIMESTAMP NOT NULL
) USING iceberg;

CREATE TABLE IF NOT EXISTS lakehouse.silver.products (
    product_id   INT NOT NULL,
    product_name STRING NOT NULL,
    category     STRING,
    brand        STRING,
    unit_price   DECIMAL(10,2) NOT NULL,
    _loaded_at   TIMESTAMP NOT NULL
) USING iceberg;

CREATE TABLE IF NOT EXISTS lakehouse.silver.customers (
    customer_id  INT NOT NULL,
    loyalty_tier STRING,
    city         STRING,
    joined_date  DATE,
    _loaded_at   TIMESTAMP NOT NULL
) USING iceberg;

CREATE TABLE IF NOT EXISTS lakehouse.silver.orders (
    order_id    BIGINT NOT NULL,
    store_id    INT NOT NULL,
    customer_id INT,                    -- empty for walk-in sales
    order_ts    TIMESTAMP NOT NULL,     -- created_at in the source
    updated_at  TIMESTAMP NOT NULL,
    _loaded_at  TIMESTAMP NOT NULL
) USING iceberg;

-- Split by day because MERGE rewrites whole files, and most changes are to recent days.
CREATE TABLE IF NOT EXISTS lakehouse.silver.order_lines (
    order_id   BIGINT NOT NULL,
    line_no    INT NOT NULL,
    order_ts   TIMESTAMP NOT NULL,      -- copied from the order
    product_id INT,
    quantity   INT NOT NULL,
    unit_price DECIMAL(10,2) NOT NULL,
    discount   DECIMAL(10,2) NOT NULL,
    net_amount DECIMAL(12,2) NOT NULL,  -- quantity x unit_price - discount
    updated_at TIMESTAMP NOT NULL,
    _loaded_at TIMESTAMP NOT NULL
) USING iceberg
PARTITIONED BY (days(order_ts));

-- Values may be empty here, because an empty value can be the reason for the rejection.
-- store_id, customer_id and order_ts come from the order, so a rejected order is kept in full.
CREATE TABLE IF NOT EXISTS lakehouse.silver.rejected_order_lines (
    order_id      BIGINT NOT NULL,
    line_no       INT NOT NULL,
    reject_reason STRING NOT NULL,      -- negative_quantity or future_date
    store_id      INT,
    customer_id   INT,
    order_ts      TIMESTAMP,
    product_id    INT,
    quantity      INT,
    unit_price    DECIMAL(10,2),
    discount      DECIMAL(10,2),
    net_amount    DECIMAL(12,2),
    updated_at    TIMESTAMP,
    _loaded_at    TIMESTAMP NOT NULL
) USING iceberg;
