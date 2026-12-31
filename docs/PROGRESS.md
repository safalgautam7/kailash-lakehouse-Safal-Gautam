# Progress

Every tool reads this first and updates it last. Newest session on top.

## Now

- **Milestone:** Day 1, setup. The stack runs, the namespaces exist and the source is profiled
- **Next step:** write the table DDL in `sql/ddl/`, starting with bronze
- **Blocked by:** nothing. The rules for silver and `dim_date` are agreed in `docs/BUSINESS_RULES.md`
- **Do not run another batch until the first load is finished**
- **Data:** we build on the stand-in data and treat it as real. The mentor may send different data later, with the same tables, but this is not certain. So never write row counts, ids or dates from this data into the code

## Daily incremental loads

The demo needs real snapshots from earlier days. Run the load once every working day.

| Date | Lines changed | Snapshot ID |
|---|---|---|

## Planted defects found

| Symptom | Proof | Fix or guard |
|---|---|---|
| 5 orders are dated in 2065 and 2066 (`created_at` and `updated_at`): 20942, 69062, 136482, 185611, 260366 | Each is exactly 40 years later than the orders with the ids before and after it | Agreed, not built: reject them in silver with a reason. The watermark must ignore future dates, or later loads would find no new orders |
| 1,200 order lines are stored twice | `(order_id, line_no)` repeats 1,200 times and every column matches. Extra amount: Rs 597,819.50 | Agreed, not built: keep one with `ROW_NUMBER()` in silver, and count the rest as removed duplicates |
| 200 order lines have a negative quantity | Values from -6 to -1, total Rs -138,918.25. None has a matching positive line for that product in the same order | Agreed, not built: reject with a reason. They are not returns: 5.2% of the known customers had bought the product before, against 5.4% for normal lines. Check again if we get real data |
| 60 order lines use a product that does not exist | Ids 9000 to 9009 are not in `products`. Total Rs 41,860.75 | Agreed, not built: keep the sale and use product key `-1` |
| Cities are spelled several ways | 600 customers (such as `KATHMANDU ` with a space) and 2 stores (` lalitpur`, `BHAKTAPUR`) | Agreed, not built: `initcap(trim(city))` in silver |
| Some orders arrive late | The 30 Dec batch added 8 orders from 27 Dec with `updated_at` still 27 Dec, earlier than the newest order already there on 29 Dec | The 3-day lookback in the incremental load. Not built yet |

## Where I corrected an AI tool

The brief asks for one concrete example. Note them as they happen.

| Date | What the tool did | What was wrong | What I did |
|---|---|---|---|

## Sessions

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

