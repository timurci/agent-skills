# New Iteration

Use this mode when Step 1 determines a new iteration.

- If an open iteration exists (spec or pass), confirm the user accepts discarding its `.work/` state (`work.sh init` keeps only `.work/ledger/`).
- Do not read plan memory.
- Run `work.sh init` now, before any `.work/` write, and keep the printed iteration id.
- In Step 4, `.work/memory/plan.md` holds only this run's agreements and rejected alternatives.
