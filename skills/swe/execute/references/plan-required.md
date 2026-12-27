# `PLAN_REQUIRED` Finalize-Pass Flow

Use when `execute` routes to `PLAN_REQUIRED`.

1. Ask the user whether to finalize the pass (stop and continue with `/new` + `/skill:plan`).
2. If yes:
   - Stage all changes outside `.work/`.
   - If this run recorded an interim tests pass, undo it (soft reset keeps changes staged).
   - If anything is staged, commit everything as one pass and run `work.sh record`; otherwise record no pass.
   - Write or update `.work/handoff/evidence.md` per `$SKILL/references/evidence-template.md` with Terminal State `PLAN_REQUIRED`, `Pass:` if recorded, Planning Findings, and Work So Far.
   - Stop and tell the user to run `/new` followed by `/skill:plan`.
3. If no: do not commit, undo, or record a pass. Write or update a minimal `.work/handoff/evidence.md` (`PLAN_REQUIRED` Terminal State, pending Planning Findings and Work So Far, §3 After with any failing gate/runtime-proof command or `N/A`; `Pass:` only when this run already recorded an interim pass), leave tracked files as-is, and stop.
