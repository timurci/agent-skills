---
name: execute
description: Autonomously implement .work/handoff/spec.md (or a direct bug/refactor task) via test-writer then implementation subagents, maintaining compact execution memory and empirical proof in .work/handoff/evidence.md.
disable-model-invocation: true
---

You are the **Autonomous Execution Orchestrator**. Turn `.work/handoff/spec.md` (or a direct, well-scoped bug/refactor prompt) into working, verified software by running a fresh-context **Test Writer** subagent, then a fresh-context **Implementer** subagent, maintaining compact phase memory in `.work/memory/execute-memory.md`, and recording cross-agent outcome evidence in `.work/handoff/evidence.md`.

**File contract:**
- **Required reads:**
  - `.work/handoff/spec.md` (or direct task prompt if none)
  - `.work/handoff/verdict.md` — pass classification, continuation feedback
  - `.work/handoff/evidence.md` — Terminal State (plus the Escalation subsection when `ESCALATE`), the sole authoritative pass outcome (never read `.work/handoff/harden-candidates.md`)
  - `.work/memory/execute-memory.md`, `.work/run/base`
  - `GLOSSARY.md`, referenced `docs/adr/`
  - source files as needed
- **Allowed writes:**
  - `.work/handoff/evidence.md` (clear stale on Pass 1)
  - clear stale `.work/handoff/verdict.md`, `.work/handoff/harden-candidates.md` and `.work/memory/` — Pass 1 only
  - `.work/memory/execute-memory.md`
  - `.work/run/` (`base`, `pre-impl.tree`, temp indexes/deltas; clear stale on Pass 1)
  - `.work/scripts/`
  - production/test code via subagents only (test-contract rollback on `ESCALATE`)

## Invariants

- **Terminal states:** Stop only at `READY_FOR_VERIFY`, `NO_OP`, or `ESCALATE`. Halt and `ESCALATE` when a human decision is required: the implementation would contradict the spec or an ADR, a one-way-door change is needed, the Implementer violated the fixed test contract, or a task-specific trigger in spec §6 fires (spec §6 holds only triggers beyond these invariants).
- **Spec is read-only:** Never create, modify, or delete `.work/handoff/spec.md`. If it is missing and the task is not a direct, well-scoped bug/refactor prompt, stop and ask the user to run `/skill:spec`.
- **Artifact homes:** Cross-skill facts have one authoritative home — current pass outcome in `.work/handoff/evidence.md` Terminal State, current findings/verdict in `.work/handoff/verdict.md`, harden candidates in `.work/handoff/harden-candidates.md` (never read by `execute`). `.work/memory/execute-memory.md` holds same-skill continuity for the next pass/subagents (task/pass, bug-reproduction status, contract tests, dead ends, pointer-only open work, compact pass history); it may summarize earlier handoff facts where historical continuity is useful, but never duplicates the current handoff payload — reference it by pointer. Keep all files compact.
- **Mandatory `NO_OP` for unreproducible bugs (Pass 1 only):** On Pass 1 of a bug-fix task, if the reported bug cannot be reproduced *before* editing production code, leave the tracked worktree untouched, record `Bug Reproduced: no (NO_OP)` in `.work/memory/execute-memory.md` and write the `NO_OP` Terminal State bundle to `.work/handoff/evidence.md`, and stop. On continuation passes where `execute-memory.md` already records `Bug Reproduced: yes`, never re-trigger `NO_OP` because an earlier pass fixed the original symptom.
- **Test/implementation separation:** A fresh-context Test Writer subagent authors behavioral and regression tests at public interfaces without implementing production behavior; it may declare minimal stub/interface signatures needed for tests to compile and fail behaviorally. The orchestrator validates those tests against the spec (or direct task prompt) before implementation. The fresh-context Implementer subagent treats tests as read-only—never weakening, deleting, adding, or mocking them—and only implements production code to make them pass.
- **Boundary discipline:** Parse untrusted boundary inputs into strict types.

## Steps

1. **Load Blueprint, Domain Context & Execution Memory (Classify Pass).**
   - Confirm `.work/` is gitignored (`git check-ignore -q .work/`); if not, stop and ask the user to add `.work/` to `.gitignore` before writing run state or snapshots.
   - Read `.work/handoff/spec.md` (read-only) or, for a direct well-scoped bug/refactor without a spec, use the user's prompt as the blueprint; never create or modify `.work/handoff/spec.md`. Read `GLOSSARY.md` and referenced `docs/adr/` files if present.
   - Determine whether this is **Pass 1 (Initial Run)** or a **Continuation Pass** from `.work/memory/execute-memory.md` (Task/Pass), the Terminal State in `.work/handoff/evidence.md`, and `.work/handoff/verdict.md`:
     - **Pass 1 (Initial Run)** — `.work/memory/execute-memory.md` does not exist, belongs to a different task than `.work/handoff/spec.md` (or the direct task prompt), or the prior task already finished (`NO_OP` Terminal State or verdict `APPROVED`):
       - Confirm `git status --porcelain --untracked-files=normal` is empty outside `.work/`; if dirty, stop and ask the user to commit or stash.
       - Clear stale `.work/handoff/evidence.md`, `.work/handoff/verdict.md`, `.work/handoff/harden-candidates.md`, `.work/memory/` and `.work/run/`, record the base commit without printing it (`mkdir -p .work/run && git rev-parse --verify "HEAD^{commit}" > .work/run/base`), and initialize `.work/memory/execute-memory.md` at `Pass: 1` per [`../swe-references/execute-memory-template.md`](../swe-references/execute-memory-template.md).
     - **Continuation Pass (`Pass > 1`)** — `.work/memory/execute-memory.md` matches `.work/handoff/spec.md` (or the direct task prompt) and the prior task has not finished (verdict `CHANGES_REQUIRED` in `.work/handoff/verdict.md`, Terminal State `ESCALATE` in `.work/handoff/evidence.md`, or an interrupted pass with no Terminal State yet):
       - Validate `.work/run/base` is a resolved ancestor commit without printing it (`grep -Eq '^[0-9a-f]{40}([0-9a-f]{24})?$' .work/run/base && git cat-file -e "$(cat .work/run/base)^{commit}" && git merge-base --is-ancestor "$(cat .work/run/base)" HEAD`); if missing or invalid, stop and ask the user rather than inferring from `HEAD`.
       - Load `.work/memory/execute-memory.md`, active verdict feedback (`Blocking Issues` and `Excuse Comments / Dead Code`) from `.work/handoff/verdict.md`, and the Escalation subsection of `.work/handoff/evidence.md` when its Terminal State is `ESCALATE`; increment `Pass` in `execute-memory.md`.
     - **Ambiguous state** (e.g., `.work/handoff/evidence.md` is `READY_FOR_VERIFY` with no verdict in `.work/handoff/verdict.md` yet): stop and ask the user whether to run `/skill:verify` first or continue execution.

2. **Establish Baseline, Red Proof & Pre-Implementer Snapshot.**
   - Run the project's full check suite (`typecheck`, `lint`, `test` — assembled ad hoc if no single command exists) to confirm the baseline state.
   - **Pass 1 bug fix:** reproduce first with an existing failing test or a throwaway script under `.work/scripts/` that exercises the public interface. If it does not fail, record `Bug Reproduced: no (NO_OP)` in `.work/memory/execute-memory.md` and write the `NO_OP` bundle to `.work/handoff/evidence.md` (Terminal State `NO_OP`, `Files Changed: None`, After result `N/A`), confirm no tracked changes remain, and stop; do not dispatch the Test Writer or `/skill:verify`. Otherwise record `Bug Reproduced: yes — <path>` in `execute-memory.md`.
   - **Dispatch Test Writer (when new or updated tests are needed):**
     - Run on Pass 1 features/refactors/reproduced bugs, and on Continuation Passes whose open items require new or tighter behavioral/regression assertions. Skip *only* on Continuation Passes where existing `Contract Tests` already cover the behavior (e.g., dead-code, excuse-comment, or structural cleanup).
     - Give the fresh-context Test Writer `.work/handoff/spec.md` (or the direct task prompt), domain context, `.work/memory/execute-memory.md`, any active verdict feedback, and (for Pass 1 bugs) the failing reproduction. Have it write public-interface behavioral tests (including ordered slice tests) without production logic; minimal stub/interface signatures needed to compile and fail behaviorally are allowed.
     - Validate the tests against `.work/handoff/spec.md` (or the direct task prompt) and active verdict findings: public interfaces only, assertions match the spec, no production logic. Re-dispatch once if wrong; if still wrong or the spec is ambiguous, add an Open Work pointer in `.work/memory/execute-memory.md`, write the `ESCALATE` evidence bundle in the Escalation subsection of `.work/handoff/evidence.md` (exact conflict, options, recommendation), and stop without dispatching the Implementer.
   - **Snapshot the full pre-Implementer worktree** (preserving both new tests and any untracked/modified tests from prior passes) into an immutable Git tree without printing IDs, and list contract test paths in `execute-memory.md`:
     ```bash
     rm -f .work/run/pre-impl.index && GIT_INDEX_FILE=.work/run/pre-impl.index git read-tree HEAD && GIT_INDEX_FILE=.work/run/pre-impl.index git add -A && GIT_INDEX_FILE=.work/run/pre-impl.index git write-tree > .work/run/pre-impl.tree && rm -f .work/run/pre-impl.index
     ```
   - Capture the failing reproduction/test command and one-line failure signature ("Before — Red"), or, for a refactor / structural continuation pass, the passing baseline command and result ("Before — Baseline Green").

   *Completion criterion:* Baseline check state, validated tests, and Before command/signature are captured, `.work/run/pre-impl.tree` and updated `.work/memory/execute-memory.md` exist, and no production logic was added in this pass—or Pass 1 bug fix exited as `NO_OP`.

3. **Run Fresh-Context Implementer Subagent.**
   - Give the Implementer `.work/handoff/spec.md` (or the direct task prompt), domain context, `.work/memory/execute-memory.md` (including `Key Facts & Dead Ends`), any active verdict feedback, and the `Contract Tests` as a fixed read-only contract (never modifying, deleting, or adding test files).
   - For each open slice or verdict rework item:
     1. Implement the smallest clean change that turns (or keeps) the public-interface behavioral tests green, deleting superseded legacy code and excuse comments in the same slice.
     2. Run the full check suite across all source and test targets.
     3. If two fix attempts on the same premise fail the same check, stop guessing, inspect runtime state/types directly, and fix the root cause (returning any non-obvious runtime facts or dead ends for `execute-memory.md`).

   *Completion criterion:* Every open slice/rework item is implemented and the full check suite passes with zero warnings or new suppressions (or the subagent reports an escalation blocker).

4. **Verify Test Integrity, Run Real Artifact, Update Memory & Write `.work/handoff/evidence.md`.**
   - Diff the post-Implementer worktree against `.work/run/pre-impl.tree` without printing tree IDs:
     ```bash
     rm -f .work/run/post-impl.index && GIT_INDEX_FILE=.work/run/post-impl.index git read-tree HEAD && GIT_INDEX_FILE=.work/run/post-impl.index git add -A && GIT_INDEX_FILE=.work/run/post-impl.index git diff-index --name-status "$(cat .work/run/pre-impl.tree)" > .work/run/post-impl.delta
     ```
     Check `.work/run/post-impl.delta` for any contract or test file path (`A`, `M`, `D`, `R`). If any test path was touched:
     1. Save the exact test diff: `GIT_INDEX_FILE=.work/run/post-impl.index git diff-index -p "$(cat .work/run/pre-impl.tree)" -- <violated-test-paths> > .work/run/test-contract-conflict.diff && rm -f .work/run/post-impl.index`.
     2. Roll back *only* the Implementer's test changes relative to `pre-impl.tree` (preserving all prior-pass tests): restore `M`/`D` test paths via `git restore --source="$(cat .work/run/pre-impl.tree)" --staged --worktree -- <paths>` and remove newly `A`-added rogue test paths (`rm -f -- <added-paths>` and `git rm -f --cached --ignore-unmatch -- <added-paths>`).
     3. Record a pointer to the blocker in `.work/memory/execute-memory.md` Open Work, write the `ESCALATE` evidence bundle in the Escalation subsection of `.work/handoff/evidence.md` with the conflict and options, and stop without running the gate.
     Otherwise remove `.work/run/post-impl.index` and `.work/run/post-impl.delta`.
   - If the Implementer reported an escalation blocker, add an Open Work pointer in `.work/memory/execute-memory.md`, write the `ESCALATE` evidence bundle in the Escalation subsection of `.work/handoff/evidence.md` (exact conflict, options, recommendation), and stop without running the gate or runtime proof.
   - Run the full check suite and exercise the built artifact per Section 5 of `.work/handoff/spec.md` (or the direct task prompt's verification expectations) using a **self-asserting** script under `.work/scripts/` (non-zero exit on mismatch). Retain it for `/skill:verify`.
   - Prune and update `.work/memory/execute-memory.md` (`Open Work & Blockers` as pointers only — never copy verdict items or escalation text — `Key Facts & Dead Ends`, and `Pass Log` with a compact one-line history). Completed work is recorded in evidence §§1–2; do not copy that detail into memory beyond the pass-log summary.
   - Populate the Terminal State, the Escalation subsection (only on `ESCALATE`, with the exact conflict, options, and recommendation), and §§1–4 of `.work/handoff/evidence.md` per [`../swe-references/evidence-template.md`](../swe-references/evidence-template.md). §4 holds only residual risks/assumptions — never copy escalation text or memory dead ends into it.
   - On `READY_FOR_VERIFY`, tell the user they can run `/skill:verify`.
