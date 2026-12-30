# Checkpoint, Tamper Check & Finalize Pass

- **When to load:** `execute` Step 4 (normal finalize) or `execute/modes/plan-required.md` (user-authorized finalize).
- **Parameters:**
  - `skip_tamper`: `false` (normal finalize) | `true` (user authorized plan/test changes via `plan-required.md`).
  - `outcome`: `ready` (runs gate + proof) | `plan-required` (commits work-so-far only; skips gate + proof).
- **Returns to:** Calling step (`execute` Step 4 or `$SKILL/modes/plan-required.md`).

## Steps

1. Stage all changes outside `.work/`: `git add -A`.
2. **Initial tamper check** (when `skip_tamper: false`):
   - Diff `git diff --cached --name-status -M -C` against this run's interim tests-checkpoint commit (if one was recorded), else against `HEAD`.
   - Flag any staged path (`A`/`M`/`D`/`R`/`T`/`C`) present in `.work/tmp/readonly-paths.txt` or matching the test layout in `$SKILL/references/definitions.md`.
   - If flagged → **stop** and route to `$SKILL/modes/escalate.md` without running the gate or runtime proof.
3. **Gate & runtime proof** (when `outcome: ready`):
   - Run the full check suite and exercise the built artifact per spec §5 using a **self-asserting** script under `.work/scripts/` (exiting non-zero on mismatch). Retain proof scripts for `/skill:verify`.
   - Run while `HEAD` is still the interim pass (or implementation is staged when no interim pass exists).
   - If either fails, attempt at most **2 repairs** within the current spec, re-running the failing check after each. If still failing → route to `$SKILL/modes/escalate.md` (if routing to `PLAN_REQUIRED`, record the failing command in `evidence.md` §3 After).
4. **Collapse interim checkpoint & commit single pass:**
   - If this run recorded an interim pass: capture `checkpoint=$(git rev-parse HEAD)` and run `$SKILL/scripts/work.sh undo` while `HEAD` is still that pass (soft-reset preserves the index and drops the interim line).
   - Re-stage any tracked files modified by gate/proof: `git add -A`.
   - If staged changes exist:
     - When `skip_tamper: false`: re-run the tamper check from Step 2 against `$checkpoint` (if captured) or `HEAD`; if any test path changed, stop and escalate.
     - Commit the staged tests and implementation as one commit, then run `$SKILL/scripts/work.sh record`.
   - If no staged changes exist: skip commit and `work.sh record` (omit `Pass:` in `evidence.md`).
