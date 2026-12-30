# Decisions

How our brief differs from the original, and why. `docs/brief.pdf` already includes the decisions below, up to 29 Dec 2026. Anything added later wins over the brief. Only I add or change decisions.

**My mentor has not approved the updated brief yet.** If something changes in the review, update `brief.pdf`, `brief.txt`, `ARCHITECTURE.md` and `CHECKLIST.md` together.

| Date | Decision | Why | Agreed by |
|---|---|---|---|
| 30 Dec 2026 | Clean, load and check with SQL files. Use Python to run the steps, and wherever it is simpler | I can explain SQL better, and the brief already asks for `MERGE INTO` and `ROW_NUMBER()` | Me |
| 28 Dec 2026 | Use RustFS instead of MinIO | MinIO's free edition is no longer maintained and its Docker images were removed. Both use the S3 protocol | The mentor's side let us look for an alternative. Still to do: tell them we chose RustFS |
| 26 Dec 2026 | Finish in 7 days instead of 10 | That is the time I have | Me |
| 28 Dec 2026 | Use bronze and silver layers before the brief's star schema | The company works this way. The brief's tables stay the same, in `lakehouse.retail` | Me. Still to do: confirm with my mentor |
| 29 Dec 2026 | Main stretch goal: concurrent writer conflict, with a correction pipeline and a shared lock | They share most of the work | Me. Starts after Milestone 4 is signed off |
| 29 Dec 2026 | File and folder names may differ from the brief | What matters is the deliverables and reading the data from the source | My mentor's side. Layout is in `ARCHITECTURE.md` |

## Open questions

Do not guess these. Ask me. Defaults, where there are any, are in section 11 of `ARCHITECTURE.md`.

- Where should the public holiday list for `is_public_holiday` come from?
- Which days count as the weekend for `is_weekend`: Saturday, or Saturday and Sunday?
- Does a load that finds no changes need a snapshot? The brief says "one snapshot per load run", but also "no new data files" when nothing changed.
