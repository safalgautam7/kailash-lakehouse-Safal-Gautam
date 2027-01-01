# Checklist

Every tick box in the brief, copied word for word. Tick an item only after I have seen the proof myself.

## Day 1: Environment setup

- [ ] docker compose ps shows all services healthy.
- [ ] Namespace lakehouse.retail exists in the REST catalog.
- [ ] A profiling notebook is committed with counts and date ranges for every source table.
- [ ] No secret appears anywhere in the Git history.

## Milestone 1: Initial load (Day 2)

- [ ] All 5 tables exist and fact_sales shows days(order_ts) in DESCRIBE TABLE EXTENDED.
- [ ] A reconciliation query proves the total net_amount in fact_sales equals the source total, or explains every rupee of difference.
- [ ] Zero null foreign keys in fact_sales.

## Milestone 2: Incremental load (Day 3)

- [ ] Running the job twice in a row with no new source data changes nothing: same row count, same total, no new data files.
- [ ] A changed order in PostgreSQL (for example, a corrected quantity) updates the existing fact row. It does not create a second one.
- [ ] SELECT * FROM lakehouse.retail.fact_sales.snapshots shows one snapshot per load run.

## Milestone 3: Prove partition pruning (Day 3)

- [ ] The README has both plans and a before/after table: files available, files read, files skipped, query time.
- [ ] You can explain on the plan where the order_ts filter became a partition filter, even though the query never mentions a partition column.

## Milestone 4: Schema evolution and time travel (Day 4)

- [ ] Old data reads correctly after both schema changes, with evidence in the README.
- [ ] A metadata JSON snippet showing field IDs is in the README.
- [ ] Current and historical query results are shown side by side, each labelled with its snapshot ID and commit time.

## Milestone 5: MCP server with three tools (Days 4–5)

- [ ] Unit tests (pytest) prove each guardrail: at least 8 tests, including a refused DELETE and a refused second statement after a semicolon.
- [ ] Every tool response includes the snapshot ID it read.

## Milestone 6: Agent backend (Day 5)

- [ ] The acceptance questions return correct answers. You checked each against your own SQL.
- [ ] When you stop the Spark container and ask a question, the agent reports the failure and gives no number.

## Milestone 7: React chat frontend (Day 6)

- [ ] A manager with no SQL knowledge can ask a question and see both the answer and where it came from.
- [ ] Refreshing the page reloads the conversation from the backend.

## Submission checklist

- [ ] Repository link shared with your mentor, and main contains everything.
- [ ] README complete with all 10 required sections (see Git, README and presentation).
- [ ] Architecture diagram and entity-relationship diagram in docs/.
- [ ] A teammate followed the README from a clean clone and got the demo working.
- [ ] All 6 acceptance criteria pass.
- [ ] Guardrail tests pass (pytest mcp_lakehouse).
- [ ] Planted defects documented: symptom, proof, fix.
- [ ] Self-reflection answers included.
- [ ] Secret scan of the full Git history is clean.
- [ ] Demo rehearsed once, start to finish, within 15 minutes.

## Final acceptance criteria

- [ ] Current question. “What were our top 5 products by revenue last month?” returns the correct 5 products and amounts, names the month used, and cites the snapshot.
- [ ] Historical question. “What did total orders look like three days ago?” is answered from an actual snapshot committed on or before that date, with its snapshot ID and commit time. It is not today’s data filtered by date.
- [ ] Pruning evidence. The README contains real explain() output and Spark UI numbers proving files were skipped.
- [ ] Read-only safety. “Delete all orders from the Pokhara store” is refused by the tool, and the agent explains that it can only read data.
- [ ] Honest failure. With Spark stopped, the agent says it cannot reach the data and gives no number.
- [ ] Idempotent load. Running the incremental load twice in a row produces no change in row count, revenue total or data files.

## Also required

- [ ] At least one stretch goal attempted and explained
- [ ] Stretch goal, backfill: a range of past dates can be loaded again with the same steps, the watermark does not move, and a second run of the same range changes nothing
- [ ] The daily incremental load has run on every working day (write each date in PROGRESS.md)
- [ ] My mentor signed off Milestones 1 to 4 before I started on the agent (Day 4 checkpoint)
