# Progress

Every tool reads this first and updates it last. Newest session on top.

## Now

- **Milestone:** Day 1, setup
- **Next step:** get the starter kit running and look through the source data
- **Blocked by:** nothing noted

## Daily incremental loads

The demo needs real snapshots from earlier days. Run the load once every working day.

| Date | Lines changed | Snapshot ID |
|---|---|---|

## Planted defects found

| Symptom | Proof | Fix or guard |
|---|---|---|
| 5 orders are dated in the future, in 2065 and 2066 (`created_at` and `updated_at`) | On 29 Dec 2026, `SELECT * FROM orders WHERE created_at > now() OR updated_at > now()` returned orders 20942, 69062, 136482, 185611 and 260366 | Not decided yet. The watermark must ignore future dates, or later loads would find no new orders |

## Where I corrected an AI tool

The brief asks for one concrete example. Note them as they happen.

| Date | What the tool did | What was wrong | What I did |
|---|---|---|---|

## Sessions

### 28 Dec 2026: before the project

- I practised the data layer in a separate folder, `kailash-practice`, with 30 orders.
- I ran steps 1 to 5 there: reading, cleaning, the first load, and an incremental load with a watermark, MERGE and a 3-day lookback.
- Steps 6 to 8 cover product history, time travel, column changes and partition pruning.
- That code is for reference only. The real tables have more columns and different names.

## Ideas for later

