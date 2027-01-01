# Progress

Every tool reads this first and updates it last. Newest session on top.

## Now

- **Milestone:** 1, initial load. The DDL for all layers and the helpers in `jobs/etl/` are written. All bronze and silver tables are loaded with the real source data, and so are `dim_date`, `dim_store` and `dim_customer` in gold
- **Next step:** `dim_product`, which keeps history, then `fact_sales`
- **New data is expected on Monday 4 Jan 2027.** Find out first if it is added to this data or replaces it. Then decide on the bronze partition, see the open questions in `docs/DECISIONS.md`
- **New stretch goal:** backfill, see section 4 of `ARCHITECTURE.md`. Nothing to build now, but in Milestone 2 keep choosing the orders separate from processing them
- **Where the data is:** on the work laptop. The Pop!_OS computer is a personal laptop without the project's volumes, so do not run `docker compose up` there
- **Do not run another batch until the first load is finished**
- **Data:** we build on the stand-in data and treat it as real. The mentor may send different data later, with the same tables, but this is not certain. So never write row counts, ids or dates from this data into the code

## Daily incremental loads

The demo needs real snapshots from earlier days. Run the load once every working day.

| Date | Lines changed | Snapshot ID |
|---|---|---|

## Planted defects found

| Symptom | Proof | Fix or guard |
|---|---|---|
| 5 orders are dated in 2065 and 2066 (`created_at` and `updated_at`): 20942, 69062, 136482, 185611, 260366 | Each is exactly 40 years later than the orders with the ids before and after it | Built in silver: rejected as `future_date`. Not built yet: the watermark must ignore future dates, or later loads would find no new orders |
| 1,200 order lines are stored twice | `(order_id, line_no)` repeats 1,200 times and every column matches. Extra amount: Rs 597,819.50 | Built in silver: `ROW_NUMBER()` keeps one. The reconciliation query must count the rest as removed duplicates |
| 200 order lines have a negative quantity | Values from -6 to -1, total Rs -138,918.25. None has a matching positive line for that product in the same order | Built in silver: rejected as `negative_quantity`. They are not returns: 5.2% of the known customers had bought the product before, against 5.4% for normal lines. Check again if we get real data |
| 60 order lines use a product that does not exist | Ids 9000 to 9009 are not in `products`. Total Rs 41,860.75 | Agreed, not built: keep the sale and use product key `-1` |
| Cities are spelled several ways | 600 customers (such as `KATHMANDU ` with a space) and 2 stores (` lalitpur`, `BHAKTAPUR`) | Built: `initcap(trim(city))` in silver |
| Some orders arrive late | The 30 Dec batch added 8 orders from 27 Dec with `updated_at` still 27 Dec, earlier than the newest order already there on 29 Dec | The 3-day lookback in the incremental load. Not built yet |

## Where I corrected an AI tool

The brief asks for one concrete example. Note them as they happen.

| Date | What the tool did | What was wrong | What I did |
|---|---|---|---|
| 1 Jan 2027 | Claude Code gave me `silver_stores.sql` and a test script to run myself | It handed me code it had not tested | Told it to do the testing, and had the rule added to `AGENTS.md` |
| 1 Jan 2027 | Claude Code wrote three gold dimensions in one step | I could not review them one by one, and `AGENTS.md` says one file at a time | Told it to do one file, tests on temporary data, then questions, before the next |

## Sessions

### 1 Jan 2027: bronze order lines

- Added `sql/load/bronze_order_lines.sql`. It adds all the lines of each `(order_id, updated_at)` version that `bronze.order_lines` does not have, and keeps the lines stored twice.
- Checked on the real source data by running all 5 bronze files twice. Run 1 added 400,724 orders and 1,202,557 order lines. Stores, products and customers were already loaded and added 0. Run 2 added 0 rows to every table.
- The source and `bronze.order_lines` match: 1,202,557 lines, Rs 601,660,401.25. The table has 1 snapshot after both runs.

### 1 Jan 2027: silver stores, products, customers and orders

- Added `silver_stores.sql`, `silver_products.sql`, `silver_customers.sql` and `silver_orders.sql` in `sql/load/`.
- Tested the last three first on made-up rows in a throwaway catalog: a price change, a messy and an empty city, a corrected order, an order dated 2066 and later fixed, a good order that became bad, and an order outside the batch.
- Loaded the real data and ran all four twice. Silver has 12 stores, 2,000 products, 20,000 customers and 400,719 orders. Run 2 changed 0 rows, and each table has 1 snapshot.
- The source has 400,724 orders. The 5 missing from silver are exactly the future-dated ones. Their lines are not in the rejects table yet.
- `silver_orders.sql` takes the copy loaded last, not the highest `updated_at`. Otherwise an order wrongly dated 2066 would keep winning after the shop corrects it.
- `silver_orders.sql` needs a `batch_orders` view. The test made it from every source order. `jobs/initial_load.py` must do the same.

### 1 Jan 2027: silver order lines and rejects

- Added `sql/views/batch_lines.sql`, which holds the rules for duplicates, rejects and `net_amount`. `silver_order_lines.sql` and `silver_rejected_order_lines.sql` both read it, so no rule is written twice. `run_sql.py` has a new `create_view` function to run it.
- Agreed and added `sql/views/` to section 3 of `ARCHITECTURE.md`.
- It finds future-dated lines by checking which orders `silver_orders.sql` left out, so it must run after that file.
- Tested first on made-up rows in a throwaway catalog: a repeated line, a negative line, a future order, an unknown product, a line removed by a correction, a good line that became bad, a future order that got its real date, and an order outside the batch.
- Loaded the real data and ran both files twice. Run 2 changed 0 rows, and each table has 1 snapshot. No line is in both tables.

| Part | Lines | Total (Rs) |
|---|---|---|
| Kept in silver | 1,201,135 | 601,193,232.75 |
| Rejected, `future_date` | 22 | 8,267.25 |
| Rejected, `negative_quantity` | 200 | -138,918.25 |
| Removed duplicates | 1,200 | 597,819.50 |
| **Source** | **1,202,557** | **601,660,401.25** |

- No repeated line has different values today. If one ever does, rule 3 says stop and look, but nothing stops the load yet. The reconciliation step should check it.

### 1 Jan 2027: three gold dimensions

- Added `dim_date.sql`, `dim_store.sql` and `dim_customer.sql` in `sql/load/`.
- Tested first on made-up rows in a throwaway catalog: a renamed store keeps its key, a new store with a lower id gets the next free key, a customer changes tier, and a holiday filled in later survives the next load.
- Loaded the real data and ran all three twice. `dim_date` has 2,660 days, `dim_store` 12 stores and `dim_customer` 20,000 customers, the last two plus the Unknown row with key `-1`. Run 2 changed 0 rows, and each table has 1 snapshot. Every line in `silver.order_lines` has a date in `dim_date`.
- `dim_date` runs from 1 Jan 2020 to 13 Apr 2027, where the current holiday notice ends. Extend it in `dim_date.sql` before sales pass that date.
- Backfill is planned as a stretch goal. My mentor asked for it.
- Unfinished: `dim_product`, `fact_sales`, reconciliation and `jobs/initial_load.py`.

### 31 Dec 2026, late: bronze orders

- Added `sql/load/bronze_orders.sql`. It adds only the `(order_id, updated_at)` versions that bronze does not have.
- Checked in a throwaway container with 3 made-up orders, using the real bronze DDL and `run_sql.py`. A corrected order was added beside its old version, and both reruns added no rows and no snapshots.
- Not checked: the real source data, RustFS and the REST catalog, because the project's volumes are not on this computer.
- The DDL, helpers and first three bronze files were committed earlier without a note here. This session did not find out whether they were run on the real data.
- Unfinished: bronze order lines, silver, the dimensions, `fact_sales`, reconciliation and `jobs/initial_load.py`.

### 31 Dec 2026: business rules

- Agreed 8 business rules and wrote them in `docs/BUSINESS_RULES.md`, after research and read-only checks on the source.
- RustFS, the bronze and silver layers and the updated brief are approved.
- `is_public_holiday` stays empty for now. The dates will come from the Nepal Gazette.
- Unfinished: nothing is built yet. Next is the bronze DDL.

### 29 and 30 Dec 2026: Day 1

- All 5 services were healthy on 29 Dec. Spark read `orders` from PostgreSQL with the right count, and the `bronze`, `silver` and `retail` namespaces were created.
- `notebooks/01_profiling.ipynb` ran in full with no errors. The findings are in its section 7 and in the table above.
- The first batch ran on 30 Dec, before the first load. It added 724 orders and corrected 20. It also changed products, and their old versions cannot be recovered. The only one traced is product 1490, from 160.00 to 176.00. Sales totals are not affected.
- `spark-connect` stopped on 30 Dec after losing its heartbeat. Restart it with `docker compose start spark-connect`. It is not needed until Milestone 5.
- Unfinished: table DDL.

### 28 Dec 2026: before the project

- I practised the data layer in a separate folder, `kailash-practice`, with 30 orders.
- I ran steps 1 to 5 there: reading, cleaning, the first load, and an incremental load with a watermark, MERGE and a 3-day lookback.
- Steps 6 to 8 cover product history, time travel, column changes and partition pruning.
- That code is for reference only. The real tables have more columns and different names.

## Ideas for later

- Add `holiday_name` to `dim_date` when the public holidays are filled in, so Dashain can be compared with Dashain. It is not in the brief.

