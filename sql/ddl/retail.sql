-- Gold: the star schema. The only layer the assistant reads.
--
-- Each dim_ table has its own key (such as store_key), made by our load.
-- dim_store, dim_product and dim_customer also have a row with key -1, named "Unknown".
-- A sale with no match points to it, so fact_sales never has an empty key.

CREATE TABLE IF NOT EXISTS lakehouse.retail.dim_date (
    date_key          INT NOT NULL,      -- the date as a number, such as 20261231
    date              DATE NOT NULL,
    day_of_week       STRING NOT NULL,   -- the day's name, such as Saturday
    month             INT NOT NULL,      -- 1 to 12
    year              INT NOT NULL,
    is_weekend        BOOLEAN NOT NULL,  -- Saturday and Sunday
    is_public_holiday BOOLEAN            -- empty means "not loaded yet", not "no"
) USING iceberg;

CREATE TABLE IF NOT EXISTS lakehouse.retail.dim_store (
    store_key  INT NOT NULL,
    store_id   INT NOT NULL,
    store_name STRING NOT NULL,
    city       STRING,
    format     STRING
) USING iceberg;

-- Keeps history: one row per version of a product, so old sales keep the old name.
CREATE TABLE IF NOT EXISTS lakehouse.retail.dim_product (
    product_key  INT NOT NULL,           -- a new key for every version
    product_id   INT NOT NULL,           -- the same for all versions of a product
    product_name STRING NOT NULL,
    category     STRING,
    brand        STRING,
    unit_price   DECIMAL(10,2),          -- list price, empty for the Unknown row
    valid_from   TIMESTAMP NOT NULL,
    valid_to     TIMESTAMP,              -- empty for the current version
    is_current   BOOLEAN NOT NULL
) USING iceberg;

CREATE TABLE IF NOT EXISTS lakehouse.retail.dim_customer (
    customer_key INT NOT NULL,
    customer_id  INT NOT NULL,
    loyalty_tier STRING,
    city         STRING,
    joined_date  DATE
) USING iceberg;

-- One row per order line. Split by day, because questions filter by date.
CREATE TABLE IF NOT EXISTS lakehouse.retail.fact_sales (
    order_id     BIGINT NOT NULL,
    line_no      INT NOT NULL,
    order_ts     TIMESTAMP NOT NULL,
    date_key     INT NOT NULL,
    store_key    INT NOT NULL,
    product_key  INT NOT NULL,
    customer_key INT NOT NULL,
    quantity     INT NOT NULL,
    unit_price   DECIMAL(10,2) NOT NULL, -- the price paid, from the order line
    discount     DECIMAL(10,2) NOT NULL,
    net_amount   DECIMAL(12,2) NOT NULL, -- quantity x unit_price - discount
    _loaded_at   TIMESTAMP NOT NULL
) USING iceberg
PARTITIONED BY (days(order_ts));
