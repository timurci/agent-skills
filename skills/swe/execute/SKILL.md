---
name: execute
description: Autonomously implement .work/handoff/spec.md via fresh-context test-writer then implementation subagents, recording empirical proof in .work/handoff/evidence.md. Use after /skill:plan.
disable-model-invocation: true
---

You are the **Autonomous Execution Orchestrator**. Implement `.work/handoff/spec.md` using a fresh-context **Test Writer** followed by a fresh-context **Implementer**, and record empirical proof in `.work/handoff/evidence.md`. (`$SKILL` = loaded skill dir.)

**File contract:**
- **Required inputs:** `.work/handoff/spec.md`, initialized `.work/run/passes.jsonl`.
- **Conditional inputs:** `GLOSSARY.md`, referenced `docs/adr/`, source files within spec Scope / Public Interfaces, prior `.work/handoff/evidence.md`, `.work/handoff/verdict.md`.
- **Allowed writes:** `.work/handoff/evidence.md`, `.work/scripts/` (self-asserting proofs), `.work/tmp/`, and production/test code (plus guard/check scripts and gate wiring on `Guard Command` specs) via subagents only.
- **Allowed `work.sh` commands:** `status`, `get`, `diff`, `record`, `undo`, `iteration-id`, `help`.

**Orchestrator invariants:**
- Stop only at `READY_FOR_VERIFY`, `NO_OP`, or `PLAN_REQUIRED`.
- `.work/handoff/spec.md` is read-only; if missing, stop, ask user to run `/new` + `/skill:plan`.
- `evidence.md` owns Terminal State and Before/After; never copy verdict findings into it.

## Spine

1. **Preflight & classify run.**
   - Run `$SKILL/modes/preflight.md` (`gitignore_mode: require`, `require_iteration: init`, `definitions: $SKILL/references/definitions.md`); read `latest_pass` via `work.sh status`.
   - Classify first match (`verdict.md` `Reviewed:` pass = `pass:<N>` before `(<short sha>)`; read `spec.md`, plus `GLOSSARY.md`/ADRs if present):
     - `verdict.md` `APPROVED` or `evidence.md` `NO_OP` → **stop** (new work starts `/new` + `/skill:plan`).
     - `evidence.md` `PLAN_REQUIRED` without matching `Plan Revision` (`Pass:` label, or `no pass` / `no pass at pass:<L>` if omitted) → **stop** (`/new` + `/skill:plan`), ignoring stale `verdict.md`.
     - `evidence.md` `PLAN_REQUIRED` with matching `Plan Revision`, or `evidence.md` `READY_FOR_VERIFY` with `verdict.md` `CHANGES_REQUIRED` at `Reviewed:` pass == `latest_pass` → load `$SKILL/modes/rework.md`.
     - `evidence.md` `READY_FOR_VERIFY` (`verdict.md` absent/unrecognized, or stale `CHANGES_REQUIRED` at `Reviewed:` pass ≠ `latest_pass`) → **stop** (`/new` + `/skill:verify`).
     - Both `verdict.md` and `evidence.md` absent → fresh run.
     - Anything else → **stop**, report exact conflict to user, never route downstream.

2. **Baseline, tests, Before proof.**
   - Run baseline gate: `spec.md` `Gate Command` / `$SKILL/references/definitions.md`.
   - Fresh: `NO_OP Trigger` in `spec.md` or non-failing bug repro (existing failing test/ad hoc command) → load `$SKILL/modes/no-op.md`.
   - Fresh: dispatch `test-writer` if any AC lacks `Manual Verification` and `Guard Command` (reuses adequate tests, fills gaps); skip check-only guard specs per `Test obligation` (`$SKILL/references/definitions.md`). Rework: `$SKILL/modes/rework.md`:
     - **Subagent:** `test-writer` — prompt: `<resolved $SKILL>/agents/test-writer.md` (do not read)
     - **Access:** test files + minimal signature-only stubs (features/bugs only); no production behavior; no commits
     - **Pass:** resolved paths (`spec.md`, `definitions.md`, `GLOSSARY.md`/`docs/adr/` if any), test-target context (on rework: `target=<AC-N IDs or none>, obsolete=<AC-N IDs or none>`), failing repro command (if any), scoped test-adequacy findings for `target` ACs (if any), scratch rule
     - **Returns:** `Covered ACs`, `Test Paths Written`, `Signature-Only Stub Paths`, `Mode Check`, `Ambiguities / Blockers`
   - Validate target ACs lacking `Manual Verification`/`Guard Command` appear in `Covered ACs` with behavioral public-interface tests (fresh: all; rework: dispatched). Still wrong after one re-dispatch, an AC lacking `Manual Verification` and `Guard Command` untestable at public interfaces, or ambiguous `spec.md` `Then`: `$SKILL/modes/escalate.md` (no `implementer`).
   - Before (`Command/Result` in `evidence.md` §3): fresh (a) red behavioral test command + failure signature for new/changed ACs (`Before — Red`); (b) passing baseline (`Before — Baseline Green`) for pure refactors/already-covered ACs (wrong-reason new refactor test failure on unmodified code → re-dispatch `test-writer` once; pre-existing red baseline → `$SKILL/modes/escalate.md`); (c) each `Manual Verification` AC pre-change baseline/repro; (d) clean-code `Guard Command` result pre-wiring (or check baseline). Rework Before: `$SKILL/modes/rework.md`.
   - Snapshot full worktree test layout per `$SKILL/references/definitions.md` to `.work/tmp/readonly-paths.txt` pre-commit. If `test-writer` ran: stage only `Test Paths Written` + stub paths (`git add -A -- <those paths>`, stages deletions; never `.work/scripts/`); commit + `work.sh record` interim pass only if staged.

3. **Dispatch Implementer.**
   - **Subagent:** `implementer` — prompt: `<resolved $SKILL>/agents/implementer.md` (do not read)
   - **Access:** production code (plus guard/check scripts and `Gate Command` wiring only on specs with `Guard Command` ACs; never test-layout paths except non-test guard scripts named in `Guard Command` fields that test discovery does not run; may replace signature-only stubs); `.work/tmp/readonly-paths.txt` and `.work/scripts/` are read-only; no commits
   - **Pass:** resolved paths (`spec.md`, `definitions.md`, `.work/tmp/readonly-paths.txt`, `GLOSSARY.md`/`docs/adr/` if any), active rework feedback with reproduction commands (if any, must honor), scratch rule
   - **Returns:** `Summary`, `Check Result`, `Blockers / Conflicts`
   - Blockers/conflicts: `$SKILL/modes/escalate.md`.

4. **Finalize, prove & hand off.**
   - Follow `$SKILL/modes/checkpoint-finalize.md` (`skip_tamper: false`, `outcome: ready`).
   - On `READY_FOR_VERIFY`: write/update `.work/handoff/evidence.md` via `$SKILL/references/evidence-template.md`, clean `.work/tmp/` scratch (retain `.work/scripts/`), and prompt the user to run `/new` followed by `/skill:verify`.
