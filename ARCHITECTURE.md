# Architecture

How the Kailash Mart lakehouse and assistant fit together, and the rules each part must follow.

- `docs/brief.pdf` says **what** to build. This file says **how** we build it. If they disagree, the brief wins, unless `docs/DECISIONS.md` lists the change.
- `docs/BUSINESS_RULES.md` says what the data means. The silver and gold SQL and the assistant's system prompt follow it.
- Lines marked **Default** are choices the brief leaves open. They hold until I or my mentor change them.
- Nothing here is built yet. `docs/PROGRESS.md` says what exists.

## 1. The big picture

```mermaid
flowchart LR
    PG[(PostgreSQL pos_db<br/>5 source tables)]
    subgraph LH[Iceberg lakehouse: files in RustFS, table list in the REST catalog]
        B[bronze<br/>exact copies] --> S[silver<br/>cleaned + rejects] --> G[retail = gold<br/>star schema]
    end
    PG -->|Spark batch jobs, JDBC| B
    G -->|Spark Connect, read only| M[MCP server<br/>3 tools]
    M --> A[FastAPI + Claude Agent SDK]
    A --> R[React chat + Evidence panel]
    A --> P[(PostgreSQL schema app<br/>conversations)]
```

Data moves left to right only. The assistant reads `lakehouse.retail` and nothing else. It never reads `pos_db`, bronze or silver, and it never writes to the lakehouse.

| Part | Its one job | Technology |
|---|---|---|
| Source | The shop's till data. We only read it | PostgreSQL 16 |
| Jobs | Copy, clean, model, check | Spark 3.5 (PySpark) |
| Tables | History, safe commits, file skipping | Apache Iceberg, REST catalog |
| Files | Store Parquet and metadata files | RustFS (S3 protocol) |
| Tools | Run safe SELECTs and report the snapshot | Python, MCP, sqlglot, Spark Connect |
| Agent | Turn a question into tool calls and a sourced answer | FastAPI, Claude Agent SDK |
| Chat | Show the answer and its evidence | React, TypeScript, Tailwind, Jotai, TanStack Query |

## 2. Layers and tables

| Layer | Namespace | Holds | Rule |
|---|---|---|---|
| Bronze | `lakehouse.bronze` | Source rows exactly as they arrived, plus `_loaded_at` | Only add rows. Never fix, dedupe or delete |
| Silver | `lakehouse.silver` | The latest version of each row, cleaned, plus rejected rows with a reason | One good row per key |
| Gold | `lakehouse.retail` | The star schema | The only layer the assistant sees |

**Gold tables:** `dim_date`, `dim_store`, `dim_product`, `dim_customer`, `fact_sales`, with the columns in the brief.

**Control tables, also in `lakehouse.retail`:**

| Table | Holds | Used for |
|---|---|---|
| `etl_watermark` | The highest `updated_at` loaded | Where the next load starts |
| `load_runs` | One row per run: job, start, end, status, rows read, changed and rejected, error | "Did the load run?" and warning about old data |
| `correction_runs` | The same, plus who, why, which orders or dates, and the fact snapshot before and after | The correction pipeline and backfill (stretch goals) |

A no-change run still adds a row to `load_runs`. It must not touch bronze, silver or the star schema.

All tables are created by DDL files in `sql/`. Spark never infers a schema.

### Modelling rules

- **Grain:** `fact_sales` has one row per order line. Its key is `(order_id, line_no)`.
- **Partitioning:** `fact_sales` uses `days(order_ts)`, because its queries filter by date. **Default:** `silver.order_lines` uses the same. Bronze is not partitioned, because the jobs look it up by `order_id` and a day split would only create small files.
- **Surrogate keys:** each dimension has its own key, and a row with key `-1` named "Unknown". A walk-in sale, or an id with no match, points to `-1`. So the fact table has no null keys.
- **`dim_product` keeps history (SCD Type 2).** The first version starts at 2000-01-01 so old sales find it. When the name, category, brand or price changes, close the old row and add a new one. A sale joins to the version valid at `order_ts`.
- **`dim_store` and `dim_customer` keep only the latest values (Default).** The brief asks for history on products only.
- **`dim_date` is generated.** It must cover every order date and the months ahead.
- **Price:** `fact_sales.unit_price` comes from the order line (what was paid), not from `dim_product`.
- **Money:** `net_amount = quantity x unit_price - discount`, as `DECIMAL`, 2 places. Never use float.

### Time zone

Everything is reported in Nepal time (`Asia/Kathmandu`). Set it in Spark, Spark Connect and the backend.

Iceberg cuts `days()` partitions at midnight **UTC**, which is 05:45 in Nepal. So one Nepal day touches two partitions. The results are still right. It only explains why a one-day query reads two partitions.

## 3. The jobs

**SQL says what happens to the data. Python runs the steps.** Use SQL where the work is about rows, and plain Python wherever that is simpler.

```
sql/
  ddl/                  CREATE TABLE files, one per layer. Later, the Milestone 4 changes
  load/                 one file per table: work out the changes, then INSERT or MERGE
    bronze_orders.sql, silver_order_lines.sql, dim_product.sql, fact_sales.sql, ...
  views/                rules that two load files share, as a temp view
    batch_lines.sql     each order line of this run once, with net_amount and reject_reason
  checks/               reconciliation queries
jobs/
  initial_load.py       first load of all 5 tables
  incremental_load.py   daily load of new and changed orders
  correct_orders.py     stretch goal: reload chosen orders
  backfill.py           stretch goal: reload a range of past dates
  etl/
    __init__.py         empty, marks the folder as a Python package
    config.py           lookback days and connection settings read from the environment
    session.py          starts Spark
    source.py           reads PostgreSQL and makes the src_... views
    run_sql.py          runs a load file and skips the write if nothing changed. Also runs the view files
    control.py          watermark, load_runs, correction_runs
    lock.py             the shared lock (stretch goal)
```

| In SQL | In Python |
|---|---|
| Creating tables | Reading PostgreSQL over JDBC |
| Cleaning, `ROW_NUMBER()`, reject reasons | The order of the steps |
| Looking up keys, product history | Skipping a write when nothing changed |
| `INSERT` and `MERGE` | Stopping on failure, the watermark, `load_runs`, the lock |
| Reconciliation totals | Comparing the totals and deciding pass or fail |

- The job files stay short and only list the steps in order. All jobs run the same SQL files, so a cleaning rule exists in one place only.
- Don't move something to SQL only to have more SQL. If a step is one clear line of Python, leave it in Python.
- Don't build SQL by joining strings in Python. Put it in a file. The only values filled in are ones the job itself makes, such as the load time, never text a user typed.
- Create a file when a milestone first needs it, not all at once.

### What a load file looks like

Every file in `sql/load/` has exactly two statements: first the changes, then the write.

```sql
-- 1. Work out the changes
CREATE OR REPLACE TEMP VIEW changes AS
WITH new_rows AS (
  SELECT ...                          -- how the rows should look now, for the orders in this run
),
old_rows AS (
  SELECT * FROM lakehouse.retail.fact_sales
  WHERE order_id IN (SELECT order_id FROM batch_orders)
)
SELECT *, 'save' AS _action FROM (SELECT * FROM new_rows EXCEPT SELECT * FROM old_rows)
UNION ALL
SELECT *, 'delete' AS _action
FROM old_rows o LEFT ANTI JOIN new_rows n
  ON o.order_id = n.order_id AND o.line_no = n.line_no;

-- 2. Write them
MERGE INTO lakehouse.retail.fact_sales t
USING changes c
ON t.order_id = c.order_id AND t.line_no = c.line_no
WHEN MATCHED AND c._action = 'delete' THEN DELETE
WHEN MATCHED THEN UPDATE SET *
WHEN NOT MATCHED THEN INSERT *;
```

`run_sql.py` runs the first statement, counts the rows in `changes`, and runs the second only if there are any. SQL cannot skip its own write, so this small check stays in Python. It is what keeps a no-change run free of new snapshots.

- `batch_orders` is a view with the ids of the orders read in this run.
- `batch_lines` is a view made by `sql/views/batch_lines.sql`. Both order line files in silver read it. Create it after `silver_orders.sql` has run, because it looks up which orders that file left out.
- `EXCEPT` compares by position, so list the columns in the same order as the table.
- `run_sql.py` splits a file at each semicolon. Don't put a semicolon inside a comment or a text value.

### Daily load, step by step

1. Take the lock (section 4), once it exists. Until then, never run two jobs at once.
2. Read the watermark. Read orders with `updated_at` later than **watermark minus 3 days**. The 3 days catch orders that arrive late.
3. **Bronze:** add only order versions it does not have yet. A version is `(order_id, updated_at)`. Order lines have no `updated_at`, so copy the order's onto each line.
4. **Silver:** for every order read in step 2, take its latest version from bronze, dedupe with `ROW_NUMBER()`, clean it, and give bad rows a reason.
5. **Dimensions first, then `fact_sales`:** look up the keys and `MERGE` on `(order_id, line_no)`.
6. Reconcile (below). If it fails, stop here.
7. Move the watermark. Forward only, last, and never to a date in the future.
8. Write the `load_runs` row and release the lock.

Rules that keep it safe to rerun:

- **Choosing the orders is separate from processing them.** Each job only decides what goes into `batch_orders`. Steps 3 to 6 are the same for every job and never read the watermark. This is what makes backfill possible without a second pipeline.
- **Work out the changes before writing.** Compare the new rows with the table. If nothing differs, skip the write, so there is no empty snapshot.
- **One `MERGE` per table per run.** Inserts, updates and deletes go in the same `MERGE`, so each load that changes data makes one `fact_sales` snapshot.
- **Silver works from the orders read in step 2, not from "what bronze just added".** If a run dies after bronze, the next run must still repair silver and gold.
- **A line that disappears from an order, or becomes bad, is removed from `fact_sales`.** Bronze still has it.
- Products, stores and customers have no `updated_at`. Read them in full and compare.

### Reconciliation

Every rupee must be explained:

`source total = fact_sales total + rejected total + removed duplicates total`

Check line counts the same way. Differences go in the README with a reason.

### Schema changes

- Milestone 4: add `payment_method` and rename `discount` to `discount_amount` with `ALTER TABLE`, in their own file in `sql/ddl/`. Update the files in `sql/load/` at the same time. Never rebuild the table, because that loses the snapshots.
- After that, jobs use the new names. A clean clone must run the create file, then the change file.
- **An old snapshot uses its old column names.** A query as of a date before the rename must say `discount`.
- If the source gains a column we don't know, log it and carry on. If a column we need is missing, stop the load.

## 4. Two jobs at once

Iceberg protects one table for one commit. It does not protect a whole job that reads PostgreSQL and then writes many tables. So once the correction pipeline exists, every job that writes takes the same PostgreSQL advisory lock (`pg_advisory_lock(1001)`) **before it reads the source**, and holds it to the end. If the job crashes, its connection closes and the lock is released.

Readers don't need the lock.

### Correction pipeline (stretch goal, only after Milestones 1 to 4 are signed off)

`correct_orders.py` takes order ids, a reason and a name. It takes the lock, reads those orders again, adds them to bronze as a new version, and runs the same silver and gold steps for them only. It never moves the watermark. It always writes a `correction_runs` row, even when it fails.

If the source itself is wrong, fix PostgreSQL first. Never edit silver or gold by hand.

### Backfill (stretch goal, after the correction pipeline)

`backfill.py` loads a range of past dates again, for example when a shop sends a week of old sales late, or after a cleaning rule changes. It takes a first date, a last date, a reason and a name.

- It puts every order with `created_at` in that range into `batch_orders`, then runs the same steps as the daily load. Only the choice of orders is different.
- It takes the same lock, so it cannot overlap a daily load or a correction.
- It never moves the watermark, and it always writes a `correction_runs` row.
- Running the same range twice must change nothing the second time.

**Known limit:** bronze adds an order only when its `(order_id, updated_at)` is new. If the source was changed without a new `updated_at`, a backfill or a correction will not see the change. See section 11.

### Showing the conflict

For the "Concurrent writer conflict" goal, run two `MERGE`s on the same day **without** the lock, on a copy of the table, and save the error in `correction_runs`. Failed commits do not appear in Iceberg's history, so the agent needs that row to explain the failure.

## 5. MCP server

`mcp_lakehouse/` is its own long-running program. It talks to Spark through Spark Connect (port 15002) and offers `describe_lakehouse`, `query_lakehouse` and `query_lakehouse_as_of`.

Every result carries: the exact SQL run, **snapshot id and commit time for each table read**, rows (at most 500), row count, and run time. `describe_lakehouse` also gives the time of the last successful load.

### Order of checks for every query

1. Parse with sqlglot. Refuse unless it is exactly one `SELECT` (a `WITH ... SELECT` is fine).
2. Refuse any table that is not `lakehouse.retail.<table>`, or one of its metadata tables such as `.snapshots`. Check subqueries and `WITH` parts too. This also blocks reading files directly by path.
3. **Refuse `reflect`, `java_method` and `try_reflect`.** They are allowed inside a `SELECT` but run Java code on the server.
4. Refuse `VERSION AS OF` and `TIMESTAMP AS OF` written in the SQL. Time travel goes through its own tool.
5. Add `LIMIT 500`, or lower a bigger limit to 500.
6. Check that Spark answers on its port, waiting at most 2 seconds. **Without this, a stopped Spark leaves the question hanging, because the Spark client keeps retrying.**
7. Look up each table's snapshot id, then add `VERSION AS OF <id>` to the SQL. Now the snapshot we report is certainly the one we read, even if a load finishes meanwhile. Metadata tables are not pinned.
8. Run it. Give each query its own tag and stop it after 30 seconds with `interruptTag`.

Any refusal or failure returns a clear error and no rows.

### `query_lakehouse_as_of`

- `as_of` is read as Nepal time. For each table, use the latest snapshot committed at or before it.
- With `snapshot_id`, that table uses that snapshot, and the other tables use its commit time.
- If a table has no snapshot that old, return an error. Never use current data instead.
- If a column does not exist in the old snapshot, return the columns that did exist, so the agent can try again.

## 6. Agent backend

- `POST /chat` takes a message and an optional conversation id. It returns the answer, the tool calls and the conversation id.
- `GET /conversations/{id}` returns the full history with tool calls.
- Conversations live in the PostgreSQL schema `app`: `conversations`, `messages`, `tool_calls` (input, first rows, snapshots, output size, duration, error). **Default:** the backend logs in with its own database user that can use only `app`, so it cannot read the shop's tables.
- Each conversation has its own agent session. Save the session id with the conversation and pass it to `resume`. The SDK keeps its session files on the backend's own disk. If one is missing, start a new session and give it the saved messages. PostgreSQL is the record, not the SDK's files.
- Answer one message at a time per conversation.
- The brief has no login, so there are no user accounts.

### Locking the agent down

`allowed_tools` alone does **not** remove built-in tools such as Bash and file editing. These settings together leave only our tools:

```python
ClaudeAgentOptions(
    tools=[],                     # no built-in tools
    mcp_servers={"lakehouse": {"type": "http", "url": MCP_URL}},
    strict_mcp_config=True,       # no other MCP servers
    allowed_tools=[
        "mcp__lakehouse__describe_lakehouse",
        "mcp__lakehouse__query_lakehouse",
        "mcp__lakehouse__query_lakehouse_as_of",
    ],
    permission_mode="dontAsk",    # refuse anything not listed
    setting_sources=[],           # ignore this folder's AGENTS.md and Claude settings
    system_prompt=SYSTEM_PROMPT,  # from a committed file
    model=AGENT_MODEL,            # from .env: small while building, larger for the demo
    max_turns=10,
    max_budget_usd=0.25,          # per question; adjust to my key's cap
)
```

### What the system prompt must say

The brief's four rules, plus today's date in Nepal, and these definitions so that answers are the same every time:

| Words | Meaning |
|---|---|
| Revenue | `SUM(net_amount)` |
| Total orders | `COUNT(DISTINCT order_id)`, not a count of rows |
| Last month | The previous calendar month. Name it |
| Top products | Group by `product_id` and show the current name. Grouping by name or `product_key` splits a renamed product in two |
| Weekend vs weekday | Compare the **average per day**. There are fewer weekend days, so totals mislead |
| "What did X look like N days ago?" | Use `query_lakehouse_as_of`, not a date filter |
| Old data | If the last successful load is more than 1 day old, say so in the answer |

It also says: only read data, refuse to change it, and say when the data cannot answer (for example profit, since there is no cost price).

## 7. Chat page

- Jotai holds what is only on screen: the input text, the typing indicator, which Evidence panel is open.
- TanStack Query holds what comes from the backend: history and sending.
- The conversation id is in the page address, so a refresh reloads it.
- The Evidence panel shows the SQL, snapshot id, commit time and first rows for each tool call, including failed ones.
- The typing indicator follows the request's own state, so it stops on failure too.

## 8. Safety and running it

- All ports are open to this computer only. Spark Connect has no password, and anyone who reaches it can delete tables.
- Secrets live in `.env` only.
- **Snapshots are the one thing we cannot remake.** Never run `docker compose down -v`, never expire snapshots, and never drop or rebuild `fact_sales` once the daily loads begin. The snapshots live on one laptop, so do the daily loads on the laptop used for the demo.
- The daily loads must start at least 3 days before the demo.

## 9. Build order

| Milestone | Files | Done when |
|---|---|---|
| Day 1 | `notebooks/01_profiling` | All 5 tables profiled |
| 1 | `sql/ddl/`, `sql/load/`, `sql/checks/`, `jobs/initial_load.py`, and in `jobs/etl/`: `config`, `session`, `source`, `run_sql` | Every rupee explained, no null keys |
| 2 | `jobs/incremental_load.py`, `jobs/etl/control.py` | Second run changes nothing |
| 3 | `notebooks/` pruning | Files read and skipped, both tables |
| 4 | Change file in `sql/ddl/`, `notebooks/` evolution and time travel | Old rows read correctly. **Mentor signs off** |
| 5 | `mcp_lakehouse/` | At least 8 guardrail tests pass |
| 6 | `backend/` | Acceptance questions match my own SQL. Spark stopped gives no number |
| 7 | `frontend/` | Refresh keeps the chat, failure stops the indicator |
| Stretch | 1. `jobs/etl/lock.py`, `correct_orders.py`, agent explains the conflict. 2. `backfill.py`. 3. Table maintenance report. 4. Explain my query | The first one is the target. The others only if time is left |

## 10. Versions checked together

| Where | Versions |
|---|---|
| Spark image | Spark 3.5.5, Iceberg 1.8.1 |
| MCP server | Python 3.11, `pyspark[connect]==3.5.5`, `pyarrow<18`, `pandas<2.3`, `numpy<2`, `setuptools`, `mcp<2` |
| Backend | `claude-agent-sdk` 0.2.205 |

`mcp` 2.x renamed `FastMCP` to `MCPServer`, so many examples online fail with it. If the mentor's kit has other versions, use the kit's and check again.

## 11. Still open

| Question | Default until answered | Who |
|---|---|---|
| Can the source change an order without a new `updated_at`? Backfill and corrections would miss it | Assume no. Whoever fixes PostgreSQL by hand also sets `updated_at` | Mentor |
| Must a no-change load make a snapshot? | No. It is recorded in `load_runs` | Mentor |
