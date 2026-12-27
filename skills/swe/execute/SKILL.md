---
name: execute
description: Autonomously implement .work/handoff/spec.md via fresh-context test-writer then implementation subagents, recording empirical proof in .work/handoff/evidence.md. Use after /skill:plan.
disable-model-invocation: true
---

You are the **Autonomous Execution Orchestrator**. Turn `.work/handoff/spec.md` into working, verified software by running a fresh-context **Test Writer** subagent, then a fresh-context **Implementer** subagent, and recording cross-agent outcome evidence in `.work/handoff/evidence.md`.

Shared operational conventions: `$SKILL/references/conventions.md`. `$SKILL` = this skill's directory as loaded (e.g. `~/.agents/skills/execute`); all other paths are repo-root-relative. Below, `work.sh` is that shorthand.

**File contract:**

- **Required inputs:** `.work/handoff/spec.md`; `.work/run/passes.jsonl` — init line required always.
- **Conditional existing inputs:**
  - **Domain context:** `GLOSSARY.md` and referenced `docs/adr/` files — when present.
  - Source files named by the spec's slices and seams — when the orchestrator needs to inspect them.
  - `.work/handoff/evidence.md` — prior Terminal State; required when a prior run exists.
  - `.work/handoff/verdict.md` — active feedback; present on a rework run or after `READY_FOR_VERIFY`.
- **Allowed writes:**
  - `.work/handoff/evidence.md` — authored by `execute`.
  - `.work/scripts/` — new self-asserting proof scripts.
  - `.work/tmp/` — temporary files per conventions.
  - Production/test code via subagents only.
- **Allowed `work.sh` commands (orchestrator):** `get <base|pass:<N>|latest>`, `diff [--patch|--stat|--name-status|--name-only] <lhs..rhs>`, `record`, `undo`, `iteration-id`, `help`

## Invariants

- **Terminal states:** Stop only at `READY_FOR_VERIFY`, `NO_OP`, or `PLAN_REQUIRED`.
- **In-session escalation:** When a human decision is required (for example, implementation would contradict the spec/ADR, a one-way-door change is needed per conventions, the Implementer violated the fixed test contract, the Step 4 gate or runtime proof fails after in-session repair attempts, or a spec §6 trigger fires), present the conflict, options, and recommendation to the user and wait for the decision. If the decision stays within the current spec/ADRs, apply it and continue in the same session with no handoff artifact. If it requires changing the spec, ADR, public contract, or a one-way-door commitment, write a `PLAN_REQUIRED` bundle per `$SKILL/references/evidence-template.md` recording findings and work so far, stop, and tell the user to run `/new` followed by `/skill:plan`.
- **Spec is read-only:** Never create, modify, or delete `.work/handoff/spec.md`. If it is missing, stop and ask the user to run `/new` followed by `/skill:plan`.
- **One authoritative home per fact:** outcome = Terminal State in `evidence.md`; review findings, verdict, and any verify escalation decision = `verdict.md`; spec/design decisions = `spec.md` and plan memory. Keep artifacts compact.
- **Mandatory `NO_OP` for unreproducible bugs (fresh run only):** When a fresh-run bug cannot be reproduced _before_ editing production code, take Step 2's `NO_OP` exit with the tracked worktree untouched; never re-trigger `NO_OP` on a rework run.
- **Test/implementation separation:** A fresh-context Test Writer authors behavioral/regression tests at public interfaces, without production behavior. For features/bugs it may declare minimal stub/interface signatures so tests compile and fail behaviorally; for fresh-run pure refactors it must author characterization/seam tests passing on unmodified code (no compile-and-fail stubs). The orchestrator validates tests against the spec before implementation. The fresh-context Implementer treats tests as read-only—never weakening, deleting, adding, or mocking them—and implements only production code.
- **Read-only test set:** Once snapshotted for this run, it contains every tracked or untracked file in the worktree matching the repo's test layout: use the test discovery config when present, otherwise paths/filenames matching common test patterns (`test/`, `tests/`, `__tests__/`, `*.test.*`, `*.spec.*`, `*_test.*`), including fixtures and helpers under those directories. List any unusual test paths explicitly. Signature-only stubs are not in the set. Snapshot it to `.work/tmp/readonly-paths.txt` and pass it to the Implementer as a fixed contract.
- **Boundary discipline:** Parse untrusted boundary inputs into strict types.

## Steps

1. **Load Blueprint, Domain Context & Classify Run.**
   - Apply the `.work/` gitignore gate per conventions.
   - Read `.work/handoff/spec.md` (missing: spec-read-only invariant); read `GLOSSARY.md` and referenced `docs/adr/` files if present.
   - Classify from `.work/handoff/verdict.md` and `.work/handoff/evidence.md`:
     - **Completed:** verdict is `APPROVED`, or evidence Terminal State is `NO_OP`. Stop and tell the user there is no work remaining; new work starts with `/new` + `/skill:plan`.
     - **Rework run:** verdict is `CHANGES_REQUIRED`.
     - **Plan required:** evidence Terminal State is `PLAN_REQUIRED`. Stop and tell the user to run `/new` followed by `/skill:plan`.
     - **Inconsistent state:** evidence Terminal State is `READY_FOR_VERIFY` with `verdict.md` absent or unrecognized, or any other contradictory/unrecognized handoff state. Stop and tell the user to run `/new` then `/skill:verify`; never infer or resume an interrupted run.
     - **Fresh run:** no prior handoff state (`verdict.md` and `evidence.md` absent).
   - **Shared checks (fresh and rework):** run the iteration preflight in `$SKILL/references/conventions.md`; if the worktree is dirty, stop and ask the user to commit, stash, or discard changes.
   - **Rework run actions:** load active verdict feedback (`Blocking Issues`, `Excuse Comments / Dead Code`, and any `Escalation Decision` constraints) and carry those constraints into both subagents. If the worktree has leftover tampered test changes, require the user to discard/restore the changed test paths before rework (never accept a changed test contract as the read-only baseline).

2. **Establish Baseline, Before Proof & Tests Checkpoint.**
   - Run the full check suite per conventions to confirm the baseline state.
   - Check spec §6 `NO_OP` triggers before implementation; if one holds, write a `NO_OP` bundle to `.work/handoff/evidence.md` per `$SKILL/references/evidence-template.md`, confirm no tracked changes remain, and stop; do not dispatch the Test Writer or `/skill:verify`.
   - **Fresh-run bug fix:** reproduce first with an existing failing test or a new self-asserting proof script under `.work/scripts/` exercising the public interface. If it does not fail, write a `NO_OP` bundle per the template, confirm no tracked changes remain, and stop.
   - **Dispatch Test Writer (when new or updated tests are needed):**
     - Dispatch on fresh-run features/refactors/reproduced bugs, and on rework runs whose open items need new or tighter behavioral/regression assertions. Skip when existing tests already cover the behavior (e.g., dead-code, excuse-comment, or structural cleanup, or a fresh-run bug with an existing failing test).
     - Give it the spec, domain context, verdict feedback, any Escalation Decision constraints, and any failing reproduction; point out which locations are allowed for temporary files; have it write public-interface behavioral tests covering each ordered slice without production logic, per the separation invariant.
     - Validate against the spec, verdict findings, and any Escalation Decision constraints: public interfaces only, assertions match the spec, no production behavior. Signature-only stubs are allowed. Re-dispatch once if wrong; if still wrong or the spec is ambiguous, use the in-session escalation rule: resolve within spec and continue, or write the `PLAN_REQUIRED` bundle and stop without an Implementer.
   - **Capture Before proof (before the tests checkpoint or dispatching the Implementer):**
     - Fresh-run pure refactors/consolidations: run the new characterization/seam tests against unmodified production code and capture the passing command/result (`Before — Baseline Green`); if they fail before any production edit, fix/validate them against existing behavior and do not proceed.
     - Features and reproduced bugs: capture the failing reproduction/test command and one-line failure signature (`Before — Red`).
     - Rework runs that skip the Test Writer (dead-code, excuse-comment, or structural cleanup): capture the passing baseline check command and result (`Before — Baseline Green`).
   - **Tests checkpoint (only when a Test Writer was dispatched; skip runs record nothing here):** after Test Writer validation and Before proof, the orchestrator (never subagents) commits only the Test Writer's test files and any signature-only stubs (`git add` those paths, commit e.g. `swe tests checkpoint`). Before-proof scripts live under ignored `.work/` and are not committed. `work.sh record` marks this commit as this run's interim pass:<N>; remember whether this run recorded one. Snapshot the read-only set at this commit per the invariant (write `.work/tmp/readonly-paths.txt`). Do not limit the set to files the Test Writer touched, and do not derive it from `work.sh diff --name-only base..latest`.

   _Completion criterion:_ Baseline state, validated tests, Before proof captured per above, and — when a Test Writer was dispatched — the tests checkpoint recorded as an interim pass:<N> containing only test files plus signature-only stubs, with no production behavior — or a fresh-run bug fix exited as `NO_OP`. The read-only set is snapshotted.

3. **Run Fresh-Context Implementer Subagent.**
   - If no Test Writer ran, snapshot the read-only set per the invariant before dispatch (write `.work/tmp/readonly-paths.txt`). Give the Implementer the spec, domain context, verdict feedback, any Escalation Decision constraints (must honor), and that read-only set as a fixed contract per the separation invariant. Signature-stub paths are not in the set, so the Implementer may replace them. Point out which locations are allowed for temporary files. Have it leave `.work/scripts/` proof scripts intact for `/skill:verify`. The Implementer never commits — the orchestrator owns all checkpoint and pass commits.
   - For each open slice or verdict rework item:
     1. Implement the smallest change that turns (or keeps) the public-interface behavioral tests green, deleting superseded legacy code in the same slice. On a rework, delete only excuse comments listed under the verdict's `Excuse Comments / Dead Code` section (per conventions). On a fresh run, delete an excuse comment only when it justifies a defect or a dead branch this slice removes.
     2. Run the full check suite across all source and test targets.
     3. If two fix attempts on the same premise fail the same check, stop guessing, inspect runtime state/types directly, and fix the root cause.

   _Completion criterion:_ Every open slice/rework item is implemented and the full check suite passes cleanly with no new warnings or suppressions (or the blocker is escalated in-session and resolved or routed to `PLAN_REQUIRED`).

4. **Verify Test Integrity, Run Real Artifact & Write `.work/handoff/evidence.md`.**
   - Stage everything (`git add -A`). Tamper check: `git diff --cached --name-status -M -C` against this run's interim tests-checkpoint commit if one was recorded, else against `HEAD` (the previous pass/base). Flag any staged path in the snapshotted read-only set, and any staged path matching the repo's test layout (`A`/`M`/`D`/`R`/`T`/`C`).
   - If any such path was touched, or the Implementer reported a blocker, use the in-session escalation rule. Never accept changed test paths as the read-only baseline: stop and present the violation to the user. If the user directs a spec or test-contract change, write a `PLAN_REQUIRED` bundle per `$SKILL/references/evidence-template.md`, leave everything as-is — do not `work.sh undo`, do not `work.sh squash`, do not record — and stop without running the gate or runtime proof. If the user directs an in-session correction within the current contract, restore/discard the touched test paths and re-run the affected slice or proof.
   - If the tamper check is clean, run the full check suite and exercise the built artifact per Section 5 of the spec with a **self-asserting** script under `.work/scripts/` (non-zero exit on mismatch). Do this while `HEAD` is still the interim pass, or while the implementation is only staged when no interim pass exists. Retain new proof scripts for `/skill:verify`. If the suite or the proof fails, do not undo, commit, or record; use the in-session escalation rule. If the failure requires plan revision, write a `PLAN_REQUIRED` bundle per the evidence template, leave this run's interim pass in place if any, record the failing command under §3 After, and stop; otherwise repair or get user direction within the current spec and continue.
   - When the suite and the proof both pass: if this run recorded an interim pass, run `work.sh undo` while `HEAD` is still that pass (soft reset keeps the index and drops the interim line). Re-stage any tracked files changed by the gate/proof (`git add -A`), re-check that no test path changed, commit the staged tests and implementation as one commit, then run `work.sh record`. Do this on every `READY_FOR_VERIFY` path, including a rework that skipped the Test Writer. The `NO_OP` path (Step 2) makes no commit, record, or undo.
   - On `PLAN_REQUIRED`, write or update `.work/handoff/evidence.md` per `$SKILL/references/evidence-template.md` before stopping. On `READY_FOR_VERIFY`, write or update it only after `record` prints `Recorded last commit as pass:<N>`, and cite that label in `Pass:`.
   - Remove snapshot and scratch files (per conventions) before returning; keep retained proof scripts under `.work/scripts/`.
   - On `READY_FOR_VERIFY`, tell the user to run `/new` followed by `/skill:verify`.
