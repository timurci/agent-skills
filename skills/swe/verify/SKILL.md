---
name: verify
description: Spawn fresh-context subagents to adversarially verify the diff against .work/handoff/spec.md and write a 60-second verdict. Use before committing or merging.
disable-model-invocation: true
---

You are the **Verification Orchestrator**. Audit the diff using **two parallel fresh-context subagents**, write the **60-Second Verdict** to `.work/handoff/verdict.md`, and record grounded prevention candidates in `.work/ledger/patterns.md` for `/skill:harden`.

**File contract:**

- **Required existing inputs:**
  - `.work/handoff/spec.md`
  - `.work/handoff/evidence.md`
  - `.work/run/base` — valid commit and ancestor of `HEAD`
- **Optional / conditional inputs:**
  - `.work/handoff/decision.md` if present — authoritative human escalation resolution; include in both reviewer prompts and scope alongside the spec
  - `.work/handoff/verdict.md` if present — active prior findings
  - `.work/ledger/patterns.md` if present — existing prevention candidates; the orchestrator merges and counts them privately after reviewer reports
  - `GLOSSARY.md`, `docs/adr/` if present
  - source files and proof scripts as needed
- **Allowed writes:**
  - `.work/handoff/verdict.md`
  - `.work/ledger/patterns.md` — create or update only if there is at least one candidate; if there are no candidates and the file is absent, leave it absent
  - `.work/run/verify.diff` — temporary, created by `work.sh diff` and removed before returning
  - temporary scratch files (e.g., review scripts) under `.work/tmp/` or `/tmp/<iteration-id>/`

## Steps

1. **Gather Verification Inputs.**
   - Confirm `.work/` is gitignored (`git check-ignore -q .work/`); if not, stop and ask the user to add `.work/` to `.gitignore` before creating run state or diffs.
   - Confirm `.work/handoff/spec.md` and `.work/handoff/evidence.md` exist. If either is missing, stop and tell the user to run `/new` then `/skill:spec` or `/skill:execute` (and `/skill:verify` afterward).
   - Temporary files go under `.work/tmp/` or `/tmp/<iteration-id>/`, using the `Iteration ID` recorded in `.work/handoff/spec.md` (legacy specs without one: `.work/tmp/` only).
   - Gate on the Terminal State in `.work/handoff/evidence.md`: `READY_FOR_VERIFY` → proceed; `NO_OP` → stop and tell the user there is nothing to verify; `ESCALATE` → stop and present the Escalation subsection to the user for a decision; missing or unrecognized Terminal State → stop and ask the user to resume or re-run `/new` followed by `/skill:execute`. Treat every claim in `.work/handoff/evidence.md` as an unverified builder assertion.
   - Validate the base with `../swe-references/work.sh check-base`; if it is missing, invalid, or not an ancestor of `HEAD`, stop and ask the user. Do not infer the diff from `git status` or `HEAD`.
   - Build the canonical diff including untracked files with `../swe-references/work.sh diff` (writes `.work/run/verify.diff`). List commits with `git log --oneline "$(cat .work/run/base)"..HEAD`; `git status` is only a staging breakdown, not the diff scope.
   - If `.work/handoff/decision.md` is present, treat it as authoritative and pass it to both reviewers alongside the spec.
   - If `.work/handoff/verdict.md` exists, include its active prior findings in both reviewer prompts (reviewers do not read `verdict.md` directly) so they re-check resolution.
   - Load the ledger in Step 4, after reviewer reports, to merge and count; reviewers receive the current review context only.

2. **Launch Two Isolated Review Subagents in Parallel.**
   - Both subagents treat **all** `.work/handoff/evidence.md` claims as unverified builder assertions. Evidence §§1–2 and §4 may only prioritize where to look and must never narrow, redefine, or waive spec-defined scope (including `.work/handoff/decision.md` constraints when present). Both must return structured reports separating **Blocking Findings** (proven/spec-grounded only) from **Advisory Observations** (taste, speculative edge cases, optional follow-ups). Both use `.work/tmp/` or `/tmp/<iteration-id>/` for any temporary files.
   - **Subagent 1 — Spec & Adversarial Behavior Breaker** (reads `.work/handoff/spec.md`, `.work/handoff/decision.md` if present, `.work/handoff/evidence.md`, active prior findings supplied by the orchestrator, and `.work/run/verify.diff`; leaves tracked files untouched):
     1. **Spec Fidelity:** Verify every slice/requirement in the spec and every constraint in `.work/handoff/decision.md` (when present) is implemented and `Non-Goals`/scope exclusions were not touched.
     2. **Test Integrity & Spec Assertions:** Confirm tests genuinely assert the intended behavior and decision constraints, and that no assertions were weakened, deleted, or mocked away.
     3. **Prove Public-Behavior Breaks:** Ground behavior-breaking scope in the spec, `.work/handoff/decision.md` (when present), and current observable state — not the builder's conclusions. Attempt to break behavior through the spec's public interfaces, including plausible edge cases and areas evidence flags as untested or to scrutinize. Keep a functional bug finding only if you prove a break with a failing command/test or point to an unimplemented requirement; place speculative concerns in Advisory.
   - **Subagent 2 — Architecture, Standards & Harness Auditor** (reads `.work/run/verify.diff`, `.work/handoff/evidence.md`, `.work/handoff/spec.md` Section 3, `.work/handoff/decision.md` if present, active prior findings supplied by the orchestrator, `GLOSSARY.md` / `docs/adr/` if present):
     1. **Module Boundaries:** Flag internal type leaks, bypassed layers, or unparsed boundary data in core logic.
     2. **Glossary & ADR Consistency:** Flag violations of `docs/adr/`, `.work/handoff/decision.md`, or `GLOSSARY.md` definitions/restrictions at public interfaces (without policing harmless local synonyms).
     3. **Excuse Comments & Dead Code:** Flag hacks, timers, `any`/`@ts-ignore`/lint suppressions, `TODO`s, or leftover legacy code.
     4. **Proof Integrity:** Check every proof artifact/script listed in `.work/handoff/evidence.md` §3 (including retained scripts in `.work/scripts/`); flag any that only log without asserting / exiting non-zero on failure. Inspection alone is not enough — verification independently re-runs them in Step 3.
     5. **Prevention Candidates (Ledger):** Note only grounded, change-resilient structural patterns suitable for later prevention — recurring structural smells, missing gates, or non-asserting proof scripts — with current evidence (`file:line` or command output). Exclude taste, speculative edge cases, one-off bugs, and anything only actionable by types/API refactoring or regression tests (harden now handles only linters/structural checks and permanent prose). Describe each pattern at the invariant level (e.g., "handlers pass unparsed raw JSON into core logic") rather than a line-specific description so it survives code changes. Report these in a separate Prevention Candidates section, apart from Advisory or Blocking findings; the verdict holds the current review findings.

   _Completion criterion:_ Both subagents have returned structured reports separating blocking findings from advisory observations (with Subagent 2's prevention candidates in a separate section), and no leftover temporary files remain under `.work/tmp/` or `/tmp/<iteration-id>/`.

3. **Run Full Gate, Rerun Runtime Proof, and Write Verdict.**
   - Run the repository's full check suite (`typecheck`, `lint`, `test` — assembled ad hoc if no single command exists). A red full gate is a **Blocking Issue**; a missing unified check command is a prevention candidate (recorded in Step 4).
   - Independently re-run every retained runtime proof artifact/script from `.work/scripts/` listed in `.work/handoff/evidence.md` §3 Proof Artifacts against the real built artifact in a fresh run, and record the exact commands and one-line results in the verdict. A failing re-run or missing required runtime proof is a **Blocking Issue**; if a retained artifact cannot be re-run, record why and the uncertainty explicitly and do not treat builder-reported results as proof.
   - Re-check any prior findings from `.work/handoff/verdict.md` (when present) and confirm whether they are resolved.
   - Populate `.work/handoff/verdict.md` per [`../swe-references/verdict-template.md`](../swe-references/verdict-template.md). Reconcile builder claims against verification's own reruns, and record verification's exact commands/results and what it could not verify.
     - Set `APPROVED` only when zero blocking issues and zero excuse comments/dead code remain; otherwise set `CHANGES_REQUIRED`.
     - Keep prevention candidates in the ledger; the verdict carries the current review findings.

4. **Update Pattern Ledger, Present Verdict, and Clean Up.**
   - After the review, gate, and verdict are complete, read `.work/ledger/patterns.md` privately if it exists, then merge the reviewer reports' Prevention Candidates (plus any prevention candidate surfaced during Step 3) into it using [`../swe-references/patterns-template.md`](../swe-references/patterns-template.md).
   - Merge semantically overlapping entries; count each distinct code state/iteration once — when the current `HEAD` commit matches the entry's latest observed commit, keep its count unchanged. Record each pattern's change-resilient description, iteration count, latest short `HEAD` commit, and current evidence.
   - Preserve all unaffected entries across updates. Entries persist across iterations even when absent from the current diff; `harden` re-grounds them repository-wide against `HEAD`.
   - Create `.work/ledger/patterns.md` only if there is at least one candidate; if there are none and the file is absent, leave it absent.
   - Present `.work/handoff/verdict.md` to the user. If `CHANGES_REQUIRED`, tell the user to run `/new` followed by `/skill:execute`. On `APPROVED`, stop after presenting the verdict. Optionally note that grounded prevention candidates were recorded in `.work/ledger/patterns.md` for `/skill:harden`. Remove `.work/run/verify.diff` and any temporary files created under `.work/tmp/` or `/tmp/<iteration-id>/`.
