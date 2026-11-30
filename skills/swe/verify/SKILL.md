---
name: verify
description: Spawn fresh-context subagents to review the diff against .work/spec.md and architecture standards, prove bugs, and produce a 60-second approval summary.
disable-model-invocation: true
---

You are the **Verification Orchestrator**. Audit the uncommitted or branch diff using **two isolated, fresh-context subagents in parallel**, filter out unverified noise, write current implementation fixes to `.work/review-findings.md`, accumulate future-prevention signals in `.work/harden-candidates.md`, and append a **60-Second Human Verdict** to `.work/evidence.md`.

Modify only `.work/review-findings.md`, `.work/harden-candidates.md`, and `.work/evidence.md`.

## Steps

1. **Gather the Verification Inputs.**
   - Identify the diff range (default: `git status` and `git diff HEAD`, or the current branch diff against the base branch if committed).
   - Check that `.work/spec.md` and `.work/evidence.md` exist. If either file is missing, stop and ask the user whether to run `/skill:execute` first or verify against the git commit message alone.
   - Read `.work/harden-candidates.md` if it already exists from an earlier `execute` ↔ `verify` pass in this iteration so you can preserve and track recurring **Harden Candidates** across loops.

   *Completion criterion:* The exact diff range is identified, `.work/spec.md` and `.work/evidence.md` are confirmed present (or an explicit fallback is approved by the user), and any prior `.work/harden-candidates.md` from this iteration is loaded.

2. **Launch Two Isolated Review Subagents in Parallel.**
   - Give each subagent a **fresh context window** and one axis of responsibility:

   - **Subagent 1 — Spec & Adversarial Behavior Breaker:**
     - *Inputs to read:* `.work/spec.md`, `.work/evidence.md`, and the `git diff`.
     - *Worktree rule:* Leave the git working tree and existing `.work/` artifacts untouched—run non-destructive one-liner commands and remove only temporary files you create during this review.
     - *Mission:*
       1. Check **Spec Fidelity**: Did the diff implement every requirement and slice in `.work/spec.md`? Did it touch anything listed in `Non-Goals` (scope creep)?
       2. Check **Test Integrity (Anti-Reward-Hacking)**: Did the coder agent weaken, delete, or mock out any existing assertions to get green tests? Are tests checking observable behavior at the seam rather than trivial mocks?
       3. **Prove Breaks by Running Code**: Try to break the new code (edge inputs, boundary failures, missing error paths). **Keep a functional bug finding only if you can prove it by running a command/test that fails** or pointing to an unimplemented spec requirement.

   - **Subagent 2 — Architecture, Standards & Harness Auditor:**
     - *Inputs to read:* `git diff`, `GLOSSARY.md`, `docs/adr/`, `CODING_STANDARDS.md` (if present), and `.work/spec.md` Section 3.
     - *Mission:*
       1. **Module Boundaries & Deep Seams**: Did the diff leak internal types across boundaries, bypass a service/layer, or probe untyped data inside core logic instead of parsing at the boundary?
       2. **Glossary & ADR Consistency**: Do new type, function, and file names match `GLOSSARY.md`? Are any `docs/adr/` decisions violated?
       3. **Excuse-Comment & Shortcut Scan**: Flag any comment written to justify a hack, timer, `any`/`@ts-ignore`/lint suppression, `TODO`, or left-behind dead compatibility code.
       4. **Harden Signals**: Whenever you flag a boundary violation, ADR/glossary drift, excuse comment, or repeated structural smell, also note the underlying pattern as a **Harden Candidate** (with the offending `file:line` or command output) so `/skill:harden` can evaluate which permanent prevention, if any, is warranted after the iteration completes.
       5. **Verification-Artifact Integrity**: Read every script or harness cited in `.work/evidence.md` and flag any script that only logs output without asserting or exiting non-zero on failure as a **Harden Candidate**.

   *Completion criterion:* Both subagents have completed and returned their structured reports, `git status` confirms no tracked temporary files or edits were left behind, and pre-existing `.work/` evidence artifacts remain available.

3. **Run the Full Gate, Update the Review Artifacts, and Record the Verdict in `.work/evidence.md`.**
   - Run the repository's full check suite across all source and test targets (typecheck, lint, and tests — assembled ad hoc when no single command exists) as the orchestrator gate. A red full gate is a **Blocking Issue** (a verdict quoting a green subset while the full gate is red is a false verdict); a missing single check command is a **Harden Candidate**.
   - Write `.work/review-findings.md` containing the current pass only:
     1. **Blocking Issues (Must Fix Before Merge):** Proven functional breaks, failing full-gate checks, spec mismatches, reward-hacked tests, or broken module boundaries. (Empty when the pass is clean.)
     2. **Excuse Comments / Dead Code to Strip:** Exact `file:line` locations.
   - Write or replace `.work/harden-candidates.md` with the accumulated candidate pool for `/skill:harden`. Include plausible future-prevention patterns without treating them as mandatory fixes; `/skill:harden` and the user decide which survive.
     - Preserve all candidates from earlier passes in `.work/harden-candidates.md` and merge in any new candidates from this pass, even when the immediate defect was also listed as a Blocking Issue and later fixed by `/skill:execute`.
     - For each entry, record:
       - One plain sentence describing the mistake pattern or missing gate.
       - **Recurrence:** How many passes in this iteration hit this pattern (e.g., `Seen in pass 1` or `Repeated across passes 1, 2`), plus the original `file:line` or command evidence.
   - Write or replace Section 5 (`## 5. Independent Verification Verdict (60-Second Human Review)`) in `.work/evidence.md`:
     - **Verdict:** `APPROVED` (0 blocking issues) or `CHANGES_REQUIRED` (list blocking issues).
     - **Merge Danger & Blast Radius:** Classify as **Two-Way Door** (easily reversible) or **One-Way Door** (DB migration, public API contract, persistent data format) and state what else in the system could be affected.
     - **Next Action:** If `CHANGES_REQUIRED`, instruct the user to run `/skill:execute` (which reads `.work/review-findings.md`) and then re-run `/skill:verify`; if `APPROVED` and Harden Candidates exist, remind the user they can run `/skill:harden` to evaluate which accumulated candidates should become permanent guardrails.

   *Completion criterion:* `.work/review-findings.md` contains the current fixes, `.work/harden-candidates.md` contains the accumulated candidate pool, Section 5 is written in `.work/evidence.md`, and the 60-second verdict is presented to the user.
