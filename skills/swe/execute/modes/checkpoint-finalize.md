# Checkpoint, Tamper Check & Finalize Pass

- **When to load:** `execute` Step 4 (normal finalize) or `execute/modes/plan-required.md` (user-authorized finalize).
- **Parameters:**
  - `skip_tamper`: `false` (normal finalize) | `true` (user authorized plan/test changes via `plan-required.md`).
  - `outcome`: `ready` (runs gate + proof) | `plan-required` (commits work-so-far only; skips gate + proof).
- **Returns to:** Calling step (`execute` Step 4 or `$SKILL/modes/plan-required.md`).

## Steps

1. Stage all changes outside `.work/`: `git add -A`.
2. **Tamper check** (when `skip_tamper: false`, given base `<base>`):
   - Run `git diff --cached "<base>" --name-status -M -C` with `<base>` = this run's interim tests-checkpoint commit if one was recorded, else `HEAD`.
   - Flag listed paths (`A`/`M`/`D`/`R`/`T`/`C`) in `.work/tmp/readonly-paths.txt` or matching test layout (`$SKILL/references/definitions.md`), **except** non-test guard scripts named in `spec.md` `Guard Command` fields that test discovery does not run.
   - Any flagged path → **stop** and route to `$SKILL/modes/escalate.md` without gate/verification runs.
3. **Gate & verification proof** (when `outcome: ready`):
   - Run `spec.md` `Gate Command` (or full gate per `$SKILL/references/definitions.md`) and `spec.md` `Runtime Proof` when not `N/A` (execute built runnable artifact via public interfaces). Use self-asserting scripts under `.work/scripts/` (exit non-zero on mismatch) for multi-step checks, retain them for `/skill:verify`, and run while `HEAD` is still the interim pass (or implementation staged).
   - Run each `Manual Verification` reproduction and defect/edge-case rework repro. A `Manual Verification` step **unrunnable in this environment** is recorded (attempted steps + reason) in `evidence.md` §3 `Manual & Repro Verification` and §4 and is **not** a repair failure. Record results for `evidence.md` §3 After.
   - For each `Guard Command` AC, retain a self-asserting script in `.work/scripts/` (path → `Proof Scripts`) that creates a targeted-mistake fixture in a self-cleaning temp dir, asserts guard exits non-zero naming rule/why/fix on it, and exits 0 on clean code.
   - Any failing gate/runtime/guard/executed repro → dispatch `implementer` (Step 3 card + failing command) for at most **2 repairs** within spec, re-running after each; still failing → `$SKILL/modes/escalate.md` (on `PLAN_REQUIRED`, record failing command in `evidence.md` §3 After).
4. **Collapse interim checkpoint & commit single pass:**
   - If an interim pass was recorded: `checkpoint=$(git rev-parse HEAD)` and run `$SKILL/scripts/work.sh undo` while `HEAD` is still that pass.
   - Re-stage changes outside `.work/` (`git add -A`). If staged changes exist:
     - When `skip_tamper: false`, run Step 2's check with base `"${checkpoint:-HEAD}"`; if flagged, stop and escalate.
     - Commit tests + implementation as one commit, then run `$SKILL/scripts/work.sh record`.
   - If no staged changes exist: when `outcome: ready`, run `git commit --allow-empty -m "checkpoint: unchanged tree"` + `$SKILL/scripts/work.sh record` (so `Pass:` exists for `verify` preflight); when `outcome: plan-required`, skip commit/`record` (omit `Pass:`).
