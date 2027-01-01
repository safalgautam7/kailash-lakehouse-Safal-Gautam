# Kailash Mart capstone

An intern capstone: rebuild a fictional retailer's sales data as an Apache Iceberg lakehouse, then add a chat assistant that answers store managers' questions from it.

Claude Code, OpenCode and Codex all work in this folder. They share these files and cannot see each other's chats.

## Source of truth

1. `docs/brief.pdf` is the assignment, updated with our plan. `docs/brief.txt` is the same text, for searching. `docs/brief-original.pdf` is my company's first version. Don't follow it. Use it only if I ask what changed.
2. `docs/DECISIONS.md` lists why the brief changed, what is still open, and anything decided later. Later decisions win over the brief.
3. `ARCHITECTURE.md` says how we build it: layers, tables, job steps, tool checks and agent settings.
4. `docs/BUSINESS_RULES.md` says what the data means: revenue, negative quantities, weekends and so on. The SQL and the assistant's system prompt must both follow it.
5. `docs/CHECKLIST.md` holds every requirement as a tick box.
6. `docs/PROGRESS.md` says where the work is now.

If my request, the code or your own idea conflicts with the brief or `ARCHITECTURE.md`, stop and tell me. Quote the line. Do not pick one silently.

## At the start of every session

1. Read `docs/PROGRESS.md` and `docs/DECISIONS.md`.
2. Read the current milestone in `docs/brief.txt`, and the matching section of `ARCHITECTURE.md`.
3. Run `git status`. If there is uncommitted work from another session, ask me about it first.
4. Tell me in 2 or 3 lines which milestone we are on and what comes next. Wait for my go-ahead before you write code.

## At the end of every session

Update `docs/PROGRESS.md`: what was done, how it was checked, what is unfinished, and the next step. If a design choice changed, update `ARCHITECTURE.md` too, after I agree. Then suggest a commit message.

## Stay on track

- Work on one milestone at a time, in the brief's order. Do not start the agent (Milestone 5) before my mentor has signed off Milestones 1 to 4.
- Build only what the brief and `ARCHITECTURE.md` ask for. Stretch goals start after Milestone 4 is signed off, and their agent part after Milestone 6. Put other ideas under "Ideas for later" in `docs/PROGRESS.md`.
- Use only the brief's technologies and versions, plus what `docs/DECISIONS.md` allows. Ask before adding a dependency.
- Do not tick a box in `docs/CHECKLIST.md`. Show me the proof, and I tick it.
- If you find a planted defect, write down the symptom, the proof and the fix in `docs/PROGRESS.md`. Do not fix it silently.

## How to work with me

- I am new to Spark and Iceberg, and I must be able to defend every line in a Q&A.
- Make small changes, one file or one idea at a time. Say what it does, why it is written that way, how to run it, and what output to expect.
- Prefer simple code over clever code.
- SQL first, but only where it helps. Cleaning, key lookups, `INSERT`, `MERGE` and reconciliation go in `sql/`, one file per table. Reading PostgreSQL, the order of steps, skipping empty writes, the watermark and the lock stay in Python. If plain Python is simpler, use Python. See section 3 of `ARCHITECTURE.md`.
- Job files only list the steps. Helpers go in `jobs/etl/`, one purpose per file. Never copy a rule into two files.
- Before each commit, ask me 2 or 3 questions a reviewer could ask about the change. If I can't answer, explain it again before we commit.
- If I correct you, add it to "Where I corrected an AI tool" in `docs/PROGRESS.md`. The brief asks for an example.
- Commands must work in WSL (bash).
- Test your own work. After you write or change code, run it yourself, run it twice if it is a load, and show me the real output. Do not hand me untested code to check.
  Provide the commmands for me to test myself too.
- Never say something works unless you ran it. If you could not run it, say so.

## Safety

- Never read, print or commit `.env`. Use `.env.example` for the variable names.
- Never open `data_generator/generate.py`. It gives away the planted defects I must find myself.
- Before the first commit, check that `.gitignore` covers `.env`, virtual environments, `node_modules`, build output, `warehouse/` and raw data files.
- Ask me before any command that deletes data, above all `docker compose down -v`. It would destroy the old snapshots that the demo needs, and they cannot be recreated.
- Ask me before you push or rewrite Git history.

## Rules that are easy to get wrong

The reasons are in `ARCHITECTURE.md`.

Data:

- Three layers: `lakehouse.bronze` (raw, only add rows), `lakehouse.silver` (cleaned, plus rejects), `lakehouse.retail` (the brief's star schema). Both loads go through all three.
- Create tables with DDL in `sql/ddl/`. Never let Spark infer the schema.
- `fact_sales` has one row per order line, is partitioned by `days(order_ts)`, and has no null keys. No match means key `-1`.
- `net_amount` = quantity x unit_price - discount, rounded to 2 decimals. Use DECIMAL, never float.
- `dim_product` keeps history. A sale gets the product version that was valid when it was sold.
- The watermark uses `updated_at`, ignores future dates, and moves only after the load succeeds.
- Running the load twice with no new data must add no rows, files or snapshots in any layer. Only `load_runs` gets a row.
- One `MERGE` per table per run. Never drop or rebuild `fact_sales` once daily loads begin.
- Once the correction pipeline exists, every job that writes takes the shared lock before it reads PostgreSQL. Until then, never run two jobs at once.
- All dates and times are in Nepal time.

Assistant:

- It reads only `lakehouse.retail`, through the MCP tools. Every number comes from a tool result and names its snapshot. If a tool fails, it says so and gives no number.
- Set `tools=[]` in the Agent SDK. `allowed_tools` alone leaves Bash and file editing available.
- Check that Spark is reachable before each query. If Spark is stopped, its client hangs instead of failing.
- Pin each table to a snapshot id before running a query, and report that id.
- Refuse `reflect`, `java_method` and `try_reflect`, even inside a `SELECT`.

## Git

- One branch per milestone, such as `feature/m2-incremental-load`, merged through a pull request.
- Commit messages say what changed and why.
- Only one tool edits the code at a time. Commit before switching to another tool.
