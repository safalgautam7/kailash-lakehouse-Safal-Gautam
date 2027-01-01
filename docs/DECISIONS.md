# Decisions

How our brief differs from the original, and why. `docs/brief.pdf` already includes the decisions below, up to 29 Dec 2026. Anything added later wins over the brief. Only I add or change decisions.

**The updated brief is approved (31 Dec 2026).** If something in it changes later, update `brief.pdf`, `brief.txt`, `ARCHITECTURE.md` and `CHECKLIST.md` together.

| Date | Decision | Why | Agreed by |
|---|---|---|---|
| 1 Jan 2027 | Add backfill as a stretch goal, after the correction pipeline: load a range of past dates again with the same steps as the daily load. `brief.pdf` and `brief.txt` do not show it yet | My mentor asked for the update pipeline to be backfill compatible. It reuses the correction pipeline's lock and steps | My mentor, 1 Jan 2027 |
| 31 Dec 2026 | Follow the 8 rules in `docs/BUSINESS_RULES.md`, in both the SQL and the assistant | A word must mean the same in a table and in a chat answer | Me. We may define our own rules. Rule 2 (reject negative quantities) is checked again if we get real data. If we don't, it stays |
| 31 Dec 2026 | The weekend is Saturday and Sunday | Our shops are busier on both days | Me |
| 31 Dec 2026 | Leave `is_public_holiday` empty for now and fill it later from the Nepal Gazette | No question in the brief needs it. Empty means "not loaded", while `false` would be wrong | Me |
| 30 Dec 2026 | Clean, load and check with SQL files. Use Python to run the steps, and wherever it is simpler | I can explain SQL better, and the brief already asks for `MERGE INTO` and `ROW_NUMBER()` | Me |
| 28 Dec 2026 | Use RustFS instead of MinIO | MinIO's free edition is no longer maintained and its Docker images were removed. Both use the S3 protocol | Approved, 31 Dec 2026 |
| 26 Dec 2026 | Finish in 7 days instead of 10 | That is the time I have | Me |
| 28 Dec 2026 | Use bronze and silver layers before the brief's star schema (medallion architecture) | The company works this way. The brief's tables stay the same, in `lakehouse.retail` | Approved, 31 Dec 2026 |
| 29 Dec 2026 | Main stretch goal: concurrent writer conflict, with a correction pipeline and a shared lock | They share most of the work | Me. Starts after Milestone 4 is signed off |
| 29 Dec 2026 | File and folder names may differ from the brief | What matters is the deliverables and reading the data from the source | My mentor's side. Layout is in `ARCHITECTURE.md` |

## Open questions

Do not guess these. Ask me. Defaults, where there are any, are in section 11 of `ARCHITECTURE.md`.

- Can the source change an order without a new `updated_at`? If it can, a backfill would miss that change.
- Should bronze be partitioned by `days(_loaded_at)`? Decide after the new data arrives on Monday 4 Jan 2027. Until then, no: nothing filters by load date, all rows have one load date, and bronze is about 14 MB for orders and order lines. Iceberg can add a partition later without rewriting the old data.
- Does a load that finds no changes need a snapshot? The brief says "one snapshot per load run", but also "no new data files" when nothing changed.
