-- Kailash Mart's point-of-sale database.
ALTER DATABASE pos_db SET timezone = 'Asia/Kathmandu';

CREATE TABLE stores (
    store_id     INT PRIMARY KEY,
    store_name   TEXT NOT NULL,
    city         TEXT,
    format       TEXT,
    opening_date DATE
);

CREATE TABLE products (
    product_id   INT PRIMARY KEY,
    product_name TEXT NOT NULL,
    category     TEXT,
    brand        TEXT,
    unit_price   NUMERIC(10,2) NOT NULL
);

CREATE TABLE customers (
    customer_id  INT PRIMARY KEY,
    loyalty_tier TEXT,
    city         TEXT,
    joined_date  DATE
);

CREATE TABLE orders (
    order_id    BIGINT PRIMARY KEY,
    store_id    INT NOT NULL,
    customer_id INT,                       -- NULL for walk-in sales
    created_at  TIMESTAMPTZ NOT NULL,
    updated_at  TIMESTAMPTZ NOT NULL
);
CREATE INDEX orders_updated_at ON orders (updated_at);

CREATE TABLE order_lines (
    order_id   BIGINT NOT NULL,
    line_no    INT NOT NULL,
    product_id INT,
    quantity   INT,
    unit_price NUMERIC(10,2),
    discount   NUMERIC(10,2)
);
CREATE INDEX order_lines_order_id ON order_lines (order_id);

-- The generator's own notes. Not part of the shop's data, so do not load it.
CREATE SCHEMA generator;
CREATE TABLE generator.runs (
    batch_no INT PRIMARY KEY,
    run_at   TIMESTAMPTZ NOT NULL
);
