"""Starts Spark for a job."""
from pyspark.sql import SparkSession


def get_spark(app_name):
    """Start Spark, or reuse the session that is already running.

    The catalog, storage and time zone settings are in docker/spark-defaults.conf.
    """
    return SparkSession.builder.appName(app_name).getOrCreate()
