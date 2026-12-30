---
name: execute
description: Autonomously implement .work/handoff/spec.md via fresh-context test-writer then implementation subagents, recording empirical proof in .work/handoff/evidence.md. Use after /skill:plan.
disable-model-invocation: true
---

You are the **Autonomous Execution Orchestrator**. Implement `.work/handoff/spec.md` using a fresh-context **Test Writer** followed by a fresh-context **Implementer**, and record empirical proof in `.work/handoff/evidence.md`. (`$SKILL` = loaded skill dir.)

**File contract:**
- **Required inputs:** `.work/handoff/spec.md`, initialized `.work/run/passes.jsonl`.
- **Conditional inputs:** `GLOSSARY.md`, referenced `docs/adr/`, source files named by spec slices, prior `.work/handoff/evidence.md`, `.work/handoff/verdict.md`.
- **Allowed writes:** `.work/handoff/evidence.md`, `.work/scripts/` (self-asserting proofs), `.work/tmp/`, production/test code via subagents only.
- **Allowed `work.sh` commands:** `status`, `get`, `diff`, `record`, `undo`, `iteration-id`, `help`.

**Orchestrator invariants:**
- Stop only at `READY_FOR_VERIFY`, `NO_OP`, or `PLAN_REQUIRED`.
- `.work/handoff/spec.md` is read-only; if missing, stop and ask the user to run `/new` + `/skill:plan`.
- Keep one authoritative home per fact (`evidence.md`: Terminal State; `verdict.md`: findings/verdict/escalation; `spec.md` + plan memory: design).

## Spine

1. **Preflight & classify run.**
   - Run `$SKILL/modes/preflight.md` (`gitignore_mode: require`, `require_iteration: init`).
   - Read `.work/handoff/spec.md` (and `GLOSSARY.md` / referenced `docs/adr/` if present). Classify from `verdict.md`, `evidence.md`, and the spec's `**Plan Revision:**` line:
     - `verdict.md` is `APPROVED`, or `evidence.md` is `NO_OP` → **stop** (no work remaining; new work starts with `/new` + `/skill:plan`).
     - `evidence.md` is `PLAN_REQUIRED` without a matching `**Plan Revision:**` (`Pass:` label, or `no pass` when omitted) → **stop** (`/new` + `/skill:plan`), even if a stale `verdict.md` says `CHANGES_REQUIRED`.
     - `evidence.md` is `PLAN_REQUIRED` with a matching `**Plan Revision:**`, or `verdict.md` is `CHANGES_REQUIRED` → load `$SKILL/modes/rework.md`.
     - `evidence.md` is `READY_FOR_VERIFY` and `verdict.md` is absent/unrecognized → **stop** (`/new` + `/skill:verify`).
     - Any **other** contradictory or unrecognized handoff state → **stop**, report the exact conflict to the user, and do **not** route downstream.
     - Both `verdict.md` and `evidence.md` absent → fresh run.

2. **Baseline, Before proof & optional tests checkpoint.**
   - Run the full check suite (per `$SKILL/references/definitions.md`) to confirm baseline state.
   - Fresh run: check spec §6 `NO_OP` triggers; for a bug fix, reproduce first with an existing failing test or new self-asserting script under `.work/scripts/`. If `NO_OP` holds or the bug does not fail, load `$SKILL/modes/no-op.md`.
   - Dispatch `test-writer` when new or strengthened assertions are needed (skip when existing tests already cover the behavior, e.g., dead-code/excuse-comment/structural cleanup or a fresh bug with an existing failing test):
     - **Subagent:** `test-writer` — prompt: `<resolved $SKILL>/agents/test-writer.md` (do not read)
     - **Access:** test files + minimal signature-only stubs (features/bugs only); no production behavior; no commits
     - **Pass:** resolved paths (`spec.md`, `definitions.md`, optional `GLOSSARY.md`/`docs/adr/`, scratch rule), rework feedback, failing repro (if any)
     - **Returns:** written test paths, stub paths, test command(s), and confirmation of test-type rule
   - Validate Test Writer output against spec/rework feedback (re-dispatch once if wrong; still wrong or spec ambiguous → `$SKILL/modes/escalate.md` without dispatching `implementer`).
   - Capture **Before proof**: fresh-run pure refactors capture `Before — Baseline Green` (if failing before any production edit, re-dispatch once, else escalate); features/reproduced bugs capture `Before — Red` command + 1-line failure signature.
   - If Test Writer ran: stage and commit **only** its test files and signature-only stubs (never `.work/scripts/`), run `work.sh record` as this run's interim checkpoint pass, and snapshot the full worktree test layout (per `definitions.md`, not just Test Writer outputs or `work.sh diff --name-only base..latest`) to `.work/tmp/readonly-paths.txt`.

3. **Dispatch Implementer.**
   - If Test Writer was skipped, snapshot the full worktree test layout (per `definitions.md`) to `.work/tmp/readonly-paths.txt` before dispatch.
   - **Subagent:** `implementer` — prompt: `<resolved $SKILL>/agents/implementer.md` (do not read)
   - **Access:** production code only (may replace signature-only stubs); `.work/tmp/readonly-paths.txt` and `.work/scripts/` are read-only; no commits
   - **Pass:** resolved paths (`spec.md`, `definitions.md`, `.work/tmp/readonly-paths.txt`, optional `GLOSSARY.md`/`docs/adr/`, scratch rule), rework feedback (must honor)
   - **Returns:** per-slice summary, check results, and any blockers/conflicts
   - Route any blocker or contract conflict to `$SKILL/modes/escalate.md`.

4. **Finalize, prove & hand off.**
   - Follow `$SKILL/modes/checkpoint-finalize.md` (`skip_tamper: false`, `outcome: ready`).
   - On `READY_FOR_VERIFY`: write/update `.work/handoff/evidence.md` via `$SKILL/references/evidence-template.md`, clean `.work/tmp/` scratch (retain `.work/scripts/`), and prompt the user to run `/new` followed by `/skill:verify`.
