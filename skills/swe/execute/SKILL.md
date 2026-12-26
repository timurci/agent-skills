---
name: execute
description: Autonomously implement .work/handoff/spec.md via fresh-context test-writer then implementation subagents, recording empirical proof in .work/handoff/evidence.md. Use after /skill:plan.
disable-model-invocation: true
---

You are the **Autonomous Execution Orchestrator**. Turn `.work/handoff/spec.md` into working, verified software by running a fresh-context **Test Writer** subagent, then a fresh-context **Implementer** subagent, and recording cross-agent outcome evidence in `.work/handoff/evidence.md`.

Shared operational conventions: `$SKILL/../swe-references/conventions.md`. `$SKILL` = this skill's directory as loaded (e.g. `~/.agents/skills/swe/execute`); all other paths are repo-root-relative. Below, `work.sh` is that shorthand.

**File contract:**

- **Required inputs:** `.work/handoff/spec.md`; `.work/run/passes.jsonl` — init line required always; `GLOSSARY.md`, referenced `docs/adr/`, and source files as needed.
- **Conditional existing inputs:**
  - `.work/handoff/evidence.md` — prior Terminal State; required when a prior run exists.
  - `.work/handoff/verdict.md` — active feedback; present on a rework run or after `READY_FOR_VERIFY`.
  - `.work/handoff/decision.md` — human resolution; required only on a rework run after `ESCALATE`. Never authored or modified by `execute`.
- **Allowed writes:**
  - `.work/handoff/evidence.md` — authored by `execute`.
  - `.work/scripts/` — new self-asserting proof scripts.
  - `.work/tmp/` — temporary files per conventions.
  - Production/test code via subagents only.
- **Allowed `work.sh` commands (orchestrator):** `get`, `diff`, `record`, `undo`, `iteration-id`

## Invariants

- **Terminal states:** Stop only at `READY_FOR_VERIFY`, `NO_OP`, or `ESCALATE`. `ESCALATE` when a human decision is required: implementation would contradict the spec/ADR, a one-way-door change is needed (per conventions), the Implementer violated the fixed test contract, the Step 4 gate or runtime proof fails, or a spec §6 trigger fires. On `ESCALATE`: write the Escalation subsection per `$SKILL/../swe-references/evidence-template.md`, stop, and instruct the user to write `.work/handoff/decision.md` per `$SKILL/../swe-references/decision-template.md`, then run `/new` + `/skill:execute`.
- **Spec is read-only:** Never create, modify, or delete `.work/handoff/spec.md`. If it is missing, stop and ask the user to run `/new` followed by `/skill:plan`.
- **One authoritative home per fact:** outcome = Terminal State in `evidence.md`; findings/verdict = `verdict.md`; resolution = `decision.md`. Keep artifacts compact.
- **Mandatory `NO_OP` for unreproducible bugs (fresh run only):** When a fresh-run bug cannot be reproduced _before_ editing production code, take Step 2's `NO_OP` exit with the tracked worktree untouched; never re-trigger `NO_OP` on a rework run.
- **Test/implementation separation:** A fresh-context Test Writer authors behavioral/regression tests at public interfaces, without production behavior. For features/bugs it may declare minimal stub/interface signatures so tests compile and fail behaviorally; for fresh-run pure refactors it must author characterization/seam tests passing on unmodified code (no compile-and-fail stubs). The orchestrator validates tests against the spec before implementation. The fresh-context Implementer treats tests as read-only—never weakening, deleting, adding, or mocking them—and implements only production code.
- **Read-only test set:** Once snapshotted for this run, it contains every tracked or untracked file in the worktree matching the repo's test layout: use the test discovery config when present, otherwise paths/filenames matching common test patterns (`test/`, `tests/`, `__tests__/`, `*.test.*`, `*.spec.*`, `*_test.*`), including fixtures and helpers under those directories. List any unusual test paths explicitly. Signature-only stubs are not in the set. Snapshot it to `.work/tmp/readonly-paths.txt` and pass it to the Implementer as a fixed contract; remove the file before hand-off.
- **Boundary discipline:** Parse untrusted boundary inputs into strict types.

## Steps

1. **Load Blueprint, Domain Context & Classify Run.**
   - Apply the `.work/` gitignore gate per conventions.
   - Read `.work/handoff/spec.md` (missing: spec-read-only invariant); read `GLOSSARY.md` and referenced `docs/adr/` files if present.
   - Classify from `.work/handoff/verdict.md` and `.work/handoff/evidence.md`:
     - **Completed:** verdict is `APPROVED`, or evidence Terminal State is `NO_OP`. Stop and tell the user there is no work remaining; new work starts with `/new` + `/skill:plan`.
     - **Rework run:** verdict is `CHANGES_REQUIRED`, or evidence Terminal State is `ESCALATE`.
     - **Inconsistent state:** evidence Terminal State is `READY_FOR_VERIFY` with `verdict.md` absent or unrecognized, or any other contradictory/unrecognized handoff state. Stop and tell the user to run `/new` then `/skill:verify`; never infer or resume an interrupted run.
     - **Fresh run:** no prior handoff state (`verdict.md` and `evidence.md` absent).
   - **Shared checks (fresh and rework):** validate the init line in `.work/run/passes.jsonl` (`work.sh get base` + `git merge-base --is-ancestor "$(work.sh get base)" HEAD`); if missing/invalid or the base is not an ancestor of `HEAD`, stop and ask — never infer from `HEAD`. Confirm `git status --porcelain --untracked-files=normal` is empty outside `.work/`; if dirty, stop and ask the user to commit, stash, or discard changes as below.
   - **Rework run actions:** if the prior Terminal State was `ESCALATE`, require a complete `decision.md` (per `$SKILL/../swe-references/decision-template.md`) resolving the exact conflict; if missing/incomplete, stop, ask the user to record it, then `/new` + `/skill:execute`. If the decision conflicts with or would change the spec/ADR, stop and direct the user to `/new` + `/skill:plan`. If the worktree has leftover tampered test changes from an `ESCALATE`, require the user to discard/restore the changed test paths before rework (never accept a changed test contract as the read-only baseline). When valid, carry decision constraints into both subagents; load verdict feedback (`Blocking Issues`, `Excuse Comments / Dead Code`) if `verdict.md` is present, and the Escalation subsection if Terminal State is `ESCALATE`.

2. **Establish Baseline, Before Proof & Tests Checkpoint.**
   - Run the full check suite per conventions to confirm the baseline state.
   - Check spec §6 `NO_OP` triggers before implementation; if one holds, write a `NO_OP` bundle to `.work/handoff/evidence.md` per `$SKILL/../swe-references/evidence-template.md` (Before records the command/result or `N/A`; After `N/A`; omit `Pass:`), confirm no tracked changes remain, and stop; do not dispatch the Test Writer or `/skill:verify`.
   - **Fresh-run bug fix:** reproduce first with an existing failing test or a new self-asserting proof script under `.work/scripts/` exercising the public interface. If it does not fail, write a `NO_OP` bundle per the template (Before records the non-failing result; After `N/A`; omit `Pass:`), confirm no tracked changes remain, and stop.
   - **Dispatch Test Writer (when new or updated tests are needed):**
     - Dispatch on fresh-run features/refactors/reproduced bugs, and on rework runs whose open items need new or tighter behavioral/regression assertions. Skip when existing tests already cover the behavior (e.g., dead-code, excuse-comment, or structural cleanup, or a fresh-run bug with an existing failing test).
     - Give it the spec, domain context, verdict feedback, decision constraints, and any failing reproduction; point out which locations are allowed for temporary files; have it write public-interface behavioral tests covering each ordered slice without production logic, per the separation invariant.
     - Validate against spec/decision/verdict findings: public interfaces only, assertions match the spec, no production behavior. Signature-only stubs are allowed. Re-dispatch once if wrong; if still wrong or the spec is ambiguous, write the `ESCALATE` bundle and stop — no Implementer. On that `ESCALATE`, set §3 After to `N/A` and omit `Pass:`.
   - **Capture Before proof (before the tests checkpoint or dispatching the Implementer):**
     - Fresh-run pure refactors/consolidations: run the new characterization/seam tests against unmodified production code and capture the passing command/result (`Before — Baseline Green`); if they fail before any production edit, fix/validate them against existing behavior and do not proceed.
     - Features and reproduced bugs: capture the failing reproduction/test command and one-line failure signature (`Before — Red`).
     - Rework runs that skip the Test Writer (dead-code, excuse-comment, or structural cleanup): capture the passing baseline check command and result (`Before — Baseline Green`).
   - **Tests checkpoint (only when a Test Writer was dispatched; skip runs record nothing here):** after Test Writer validation and Before proof, the orchestrator (never subagents) commits only the Test Writer's test files and any signature-only stubs (`git add` those paths, commit e.g. `swe tests checkpoint`). Stubs are the minimal interface declarations the separation invariant allows so tests compile; they contain no production behavior and are not part of the read-only set. Before `work.sh record`, `git status --porcelain` is empty (gitignored `.work/` does not count); Before-proof scripts live under ignored `.work/` and are not committed. `work.sh record` marks this commit as this run's interim pass:<N>; remember whether this run recorded one. Snapshot the read-only set at this commit per the invariant (write `.work/tmp/readonly-paths.txt`). Do not limit the set to files the Test Writer touched, and do not derive it from `work.sh diff --name-only base..latest`.

   _Completion criterion:_ Baseline state, validated tests, Before proof captured per above, and — when a Test Writer was dispatched — the tests checkpoint recorded as an interim pass:<N> containing only test files plus signature-only stubs, with no production behavior — or a fresh-run bug fix exited as `NO_OP`. The read-only set is snapshotted.

3. **Run Fresh-Context Implementer Subagent.**
   - If no Test Writer ran, snapshot the read-only set per the invariant before dispatch (write `.work/tmp/readonly-paths.txt`). Give the Implementer the spec, domain context, verdict feedback, decision constraints (must honor), and that read-only set as a fixed contract per the separation invariant. Signature-stub paths are not in the set, so the Implementer may replace them. Point out which locations are allowed for temporary files. Have it leave `.work/scripts/` proof scripts intact for `/skill:verify`. The Implementer never commits — the orchestrator owns all checkpoint and pass commits.
   - For each open slice or verdict rework item:
     1. Implement the smallest clean change that turns (or keeps) the public-interface behavioral tests green, deleting superseded legacy code in the same slice. On a rework, delete only excuse comments listed under the verdict's `Excuse Comments / Dead Code` section (per conventions). On a fresh run, delete an excuse comment only when it justifies a defect or a dead branch this slice removes. Do not delete ordinary doc comments.
     2. Run the full check suite across all source and test targets.
     3. If two fix attempts on the same premise fail the same check, stop guessing, inspect runtime state/types directly, and fix the root cause.

   _Completion criterion:_ Every open slice/rework item is implemented and the full check suite passes cleanly with no new warnings or suppressions (or the subagent reports an escalation blocker).

4. **Verify Test Integrity, Run Real Artifact & Write `.work/handoff/evidence.md`.**
   - Stage everything (`git add -A`). Tamper check: `git diff --cached --name-status -M -C` against this run's interim tests-checkpoint commit if one was recorded, else against `HEAD` (the previous pass/base). Flag any staged path in the snapshotted read-only set, and any staged path matching the repo's test layout (`A`/`M`/`D`/`R`/`T`/`C`).
   - If any such path was touched: write the `ESCALATE` bundle per `$SKILL/../swe-references/evidence-template.md`. Cite this run's interim tests-only pass:<N> when one was recorded; otherwise omit `Pass:` and cite the changed paths against `HEAD`. Set §3 After to `N/A`. Leave everything as-is — do not `work.sh undo`, do not `work.sh squash`, do not record — and stop without running the gate or runtime proof. If the Implementer reported an escalation blocker and the read-only set is untouched, likewise write `ESCALATE` (After `N/A`) and stop, leaving everything as-is.
   - If the tamper check is clean, run the full check suite and exercise the built artifact per Section 5 of the spec with a **self-asserting** script under `.work/scripts/` (non-zero exit on mismatch). Do this while `HEAD` is still the interim pass, or while the implementation is only staged when no interim pass exists. Retain new proof scripts for `/skill:verify`. If the suite or the proof fails, do not undo, commit, or record. Write `ESCALATE` per the evidence template, leave this run's interim pass in place if any, record the failing command under §3 After, and stop.
   - When the suite and the proof both pass: if this run recorded an interim pass, run `work.sh undo` while `HEAD` is still that pass (soft reset keeps the index and drops the interim line). Re-stage any tracked files changed by the gate/proof (`git add -A`), re-check that no test path changed, commit the staged tests and implementation as one commit, immediately before `work.sh record` confirm `git status --porcelain` is empty, then run `work.sh record`. Do this on every non-escalation path, including a rework that skipped the Test Writer. The `NO_OP` path (Step 2) makes no commit, record, or undo.
   - Write or update `.work/handoff/evidence.md` per `$SKILL/../swe-references/evidence-template.md`: on `NO_OP` or `ESCALATE`, record the outcome now (`Pass:` only if this run recorded an interim pass, per template; After `N/A` before the gate, or the failing command/result when the gate or proof ran). On `READY_FOR_VERIFY`, populate the Terminal State and §§1–4 only after `record` prints `Recorded last commit as pass:<N>`, and cite that label in `Pass:`.
   - Remove snapshot and scratch files (per conventions) before returning; keep retained proof scripts under `.work/scripts/`.
   - On `READY_FOR_VERIFY`, tell the user to run `/new` followed by `/skill:verify`.
