-- dim_date: one row per calendar day, generated from a fixed range and not from order dates.
-- The range ends where the current public holiday notice ends. Extend it when the next one is out.
-- Only missing days are added, so holidays filled in later are never overwritten.

-- 1. Work out the changes
CREATE OR REPLACE TEMP VIEW changes AS
WITH days AS (
    SELECT explode(sequence(DATE'2020-01-01', DATE'2027-04-13')) AS date
)
SELECT CAST(date_format(date, 'yyyyMMdd') AS INT) AS date_key,
       date,
       date_format(date, 'EEEE') AS day_of_week,
       month(date) AS month,
       year(date) AS year,
       date_format(date, 'EEEE') IN ('Saturday', 'Sunday') AS is_weekend,
       CAST(NULL AS BOOLEAN) AS is_public_holiday   -- not loaded yet
FROM days
WHERE date NOT IN (SELECT date FROM lakehouse.retail.dim_date);

-- 2. Write them
INSERT INTO lakehouse.retail.dim_date
SELECT date_key, date, day_of_week, month, year, is_weekend, is_public_holiday
FROM changes;
