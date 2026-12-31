"""Reads the shop's PostgreSQL tables."""
from etl import config

TABLES = ["stores", "products", "customers", "orders", "order_lines"]


def create_source_views(spark):
    """Make one temp view per source table, such as src_orders, for the SQL files to use."""
    for table in TABLES:
        df = (
            spark.read.format("jdbc")
            .option("url", config.PG_URL)
            .option("user", config.PG_USER)
            .option("password", config.PG_PASSWORD)
            .option("driver", "org.postgresql.Driver")
            .option("dbtable", table)
            .option("fetchsize", 10000)  # rows per trip. Without it, all rows are held in memory at once
            .load()
        )
        df.createOrReplaceTempView(f"src_{table}")
