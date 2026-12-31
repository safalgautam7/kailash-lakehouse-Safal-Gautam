"""Runs a file from sql/load/, and skips the write when nothing changed."""
from pathlib import Path

LOAD_DIR = Path(__file__).parents[2] / "sql" / "load"


def run_load_file(spark, file_name):
    """Run one load file and return how many rows it changed.

    The file has two statements: the first makes the "changes" view, the second writes it.
    """
    text = (LOAD_DIR / file_name).read_text(encoding="utf-8")
    statements = [part for part in text.split(";") if part.strip()]
    if len(statements) != 2:
        raise ValueError(f"{file_name} must have exactly 2 statements, found {len(statements)}")
    find_changes, write_changes = statements

    spark.sql(find_changes)
    changed = spark.table("changes").count()
    if changed > 0:  # even an empty write would add a snapshot
        spark.sql(write_changes)
    print(f"{file_name}: {changed} rows changed")
    return changed
