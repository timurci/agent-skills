# Rework Run

- **When to load:** `execute` Step 1 loads this mode for a rework run.
- **Returns to:** `execute` Step 2 (or directly Step 4 for no-change rework).

## Rules

- **Active revisit:** check `latest_pass` from `work.sh status`. `spec.md` `Plan Revision` is active for this run only when:
  - `evidence.md` is `READY_FOR_VERIFY` with `supersedes verdict pass:<N>`, `verdict.md` `Reviewed:` pass == `pass:<N>`, and `latest_pass` == `pass:<N>`; or
  - `evidence.md` is `PLAN_REQUIRED` with `supersedes PLAN_REQUIRED pass:<M>` matching `evidence.md` `Pass:` and `latest_pass` == `pass:<M>`; or
  - `evidence.md` is `PLAN_REQUIRED` (no `Pass:`) with `supersedes PLAN_REQUIRED no pass` and `latest_pass` == `none`, or `supersedes PLAN_REQUIRED no pass at pass:<L>` and `latest_pass` == `pass:<L>`.
  On a `PLAN_REQUIRED` run where `Plan Revision` matches `evidence.md` but `latest_pass` disagrees with the line above, **stop** and report the state mismatch (fail closed). Otherwise ignore `Plan Revision` supersession and treat `AC Changes` as `none`.
- **Load feedback:**
  - From `CHANGES_REQUIRED` `verdict.md`: `Blocking Issues` (incl. repros/test-coverage findings), `Excuse Comments / Dead Code`, non-superseded `Escalation Decision` constraints; on `PLAN_REQUIRED` runs also load `evidence.md` `Planning Findings` and `Work So Far`.
  - Only when `Plan Revision` is active, drop prior verdict constraints that revised `spec.md`/ADRs override (for `supersedes PLAN_REQUIRED ...`, also against any earlier `CHANGES_REQUIRED` verdict).
- **Fail closed:** non-superseded `Escalation Decision` with `Spec Impact: spec revision required` → stop, direct user to `/new` + `/skill:plan`.
- **Pass to subagents:** loaded constraints go to `implementer` only; `test-writer` receives `test-target context` per card plus only the scoped missing/weakened/mocked-test finding text for `target` ACs (never non-AC findings).
- **`test-writer` targets & dispatch** (per `Test obligation` in `$SKILL/references/definitions.md`):
  - Build `target` = active `AC Changes` `changed` ACs lacking `Manual Verification`/`Guard Command`, plus `AC-N` IDs from `Blocking Issues` missing/weakened/gutted-test findings lacking both; if `interfaces_changed=yes` or `ingestion_changed=yes` on an active revisit, add all non-manual non-guard ACs as target candidates (update only tests affected by the change).
  - Build `obsolete` = active `AC Changes` `removed` IDs plus `test_obsolete` IDs (ACs newly carrying `Manual Verification`/`Guard Command`).
  - Dispatch `test-writer` iff `target` or `obsolete` is non-empty, passing `test-target context` as `target=<ids|none>, obsolete=<ids|none>` (plus failing repro command and scoped test-adequacy findings for `target` ACs, if any). Otherwise skip `test-writer`.
- **Never exit `NO_OP`:** report unreproducible items to user in-session and in `evidence.md` §1. If no code/test edits are needed, capture Before proof below, snapshot full worktree test layout per `$SKILL/references/definitions.md` to `.work/tmp/readonly-paths.txt`, skip `test-writer` and `implementer`, and go directly to `execute` Step 4.
- **Before proof on rework:** `test-writer` ran → record its `Mode Check` command(s) + pre-`implementer` results (red signature for failing new, changed-`Then`, or strengthened tests; `Baseline green` result otherwise); `test-writer` skipped → failing repro + signature (`Before — Red`) on defect rework, else passing baseline check + result (`Before — Baseline Green`).
