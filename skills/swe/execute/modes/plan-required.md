# `PLAN_REQUIRED` Finalize-Pass Flow

- **When to load:** Escalation routes to `PLAN_REQUIRED`.
- **Returns to:** `Stop` (handoff to `/new` + `/skill:plan`).

## Steps

1. Ask the user whether to finalize the pass before stopping for `/new` + `/skill:plan`.
2. **If yes:**
   - Call `$SKILL/modes/checkpoint-finalize.md` with `skip_tamper: true`, `outcome: plan-required` (stages changes outside `.work/`, undoes any interim tests pass, commits + runs `work.sh record` if staged; otherwise records no pass).
   - Write/update `.work/handoff/evidence.md` via `$SKILL/references/evidence-template.md` (`PLAN_REQUIRED`, `Planning Findings`, `Work So Far`, `Pass:` if recorded, and §3 After with any failing gate or verification command or `N/A`).
   - Clean `.work/tmp/` scratch, tell the user to run `/new` + `/skill:plan`, and stop.
3. **If no:**
   - Do **not** commit, undo, or record a pass.
   - Write/update a minimal `.work/handoff/evidence.md` (`PLAN_REQUIRED`, pending `Planning Findings` & `Work So Far`, §3 After with any failing gate or verification command or `N/A`, omit `Pass:`).
   - Leave tracked files as-is, tell the user to run `/new` + `/skill:plan`, and stop.
