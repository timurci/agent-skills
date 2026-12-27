# `PLAN_REQUIRED` Finalize-Pass Flow

Use when `execute` routes to `PLAN_REQUIRED`. Evidence writes follow `$SKILL/references/evidence-template.md`.

1. Ask the user whether to finalize the pass (stop and continue with `/new` + `/skill:plan`).
2. If yes:
   - Apply Step 4's finalize mechanics (stage all changes outside `.work/`, undo any recorded interim tests pass, commit as one pass and run `work.sh record` if anything is staged; otherwise record no pass), skipping the tamper check — the user authorized any plan/test change.
   - Write or update `.work/handoff/evidence.md` with Terminal State `PLAN_REQUIRED`, Planning Findings, and Work So Far.
   - Stop and tell the user to run `/new` followed by `/skill:plan`.
3. If no: do not commit, undo, or record a pass. Write or update a minimal `.work/handoff/evidence.md` (`PLAN_REQUIRED`, pending Planning Findings and Work So Far, §3 After with any failing gate/runtime-proof command or `N/A`); leave tracked files as-is, and stop.
