---
name: verify
description: Spawn fresh-context subagents to review the diff against .work/spec.md and architecture standards, prove bugs, and produce a 60-second approval summary.
disable-model-invocation: true
---

You are the **Verification Orchestrator**. Audit the uncommitted or branch diff using **two isolated, fresh-context subagents in parallel**, filter out unverified noise, write actionable structural findings to `.work/review-findings.md`, and append a **60-Second Human Verdict** to `.work/evidence.md`.

Modify only `.work/review-findings.md` and `.work/evidence.md`.

## Steps

1. **Gather the Verification Inputs.**
   - Identify the diff range (default: `git status` and `git diff HEAD`, or the current branch diff against the base branch if committed).
   - Check that `.work/spec.md` and `.work/evidence.md` exist. If either file is missing, stop and ask the user whether to run `/skill:execute` first or verify against the git commit message alone.

   *Completion criterion:* The exact diff range is identified and `.work/spec.md` and `.work/evidence.md` are confirmed present (or an explicit fallback is approved by the user).

2. **Launch Two Isolated Review Subagents in Parallel (`subagent` tool, `tasks` array).**
   - Give each subagent a **fresh context window** and one axis of responsibility:

   - **Subagent 1 — Spec & Adversarial Behavior Breaker (`profile: "worker"`):**
     - *Inputs to read:* `.work/spec.md`, `.work/evidence.md`, and the `git diff`.
     - *Worktree rule:* Leave the git working tree untouched—run non-destructive one-liner commands or clean up any temporary reproduction script before finishing.
     - *Mission:*
       1. Check **Spec Fidelity**: Did the diff implement every requirement and slice in `.work/spec.md`? Did it touch anything listed in `Non-Goals` (scope creep)?
       2. Check **Test Integrity (Anti-Reward-Hacking)**: Did the coder agent weaken, delete, or mock out any existing assertions to get green tests? Are tests checking observable behavior at the seam rather than trivial mocks?
       3. **Prove Breaks by Running Code**: Try to break the new code (edge inputs, boundary failures, missing error paths). **Keep a functional bug finding only if you can prove it by running a command/test that fails** or pointing to an unimplemented spec requirement.

   - **Subagent 2 — Architecture, Standards & Harness Auditor (`profile: "scout"`):**
     - *Inputs to read:* `git diff`, `GLOSSARY.md`, `docs/adr/`, `CODING_STANDARDS.md` (if present), and `.work/spec.md` Section 3.
     - *Mission:*
       1. **Module Boundaries & Deep Seams**: Did the diff leak internal types across boundaries, bypass a service/layer, or probe untyped data inside core logic instead of parsing at the boundary?
       2. **Glossary & ADR Consistency**: Do new type, function, and file names match `GLOSSARY.md`? Are any `docs/adr/` decisions violated?
       3. **Excuse-Comment & Shortcut Scan**: Flag any comment written to justify a hack, timer, `any`/`@ts-ignore`/lint suppression, `TODO`, or left-behind dead compatibility code.
       4. **Linter Candidates**: For every violation found, classify whether it is **Mechanical** (can be caught by a 15-line script or linter rule in the future) or **Judgment-only**.

   *Completion criterion:* Both subagents have completed and returned their structured reports, and `git status` confirms no temporary files or edits were left behind by Subagent 1.

3. **Synthesize Findings into `.work/review-findings.md` and Update `.work/evidence.md`.**
   - Write `.work/review-findings.md` containing:
     1. **Blocking Issues (Must Fix Before Merge):** Proven functional breaks, spec mismatches, reward-hacked tests, or broken module boundaries.
     2. **Excuse Comments / Dead Code to Strip:** Exact file:line locations.
     3. **Harden Candidates (For `/skill:harden`):** Any recurring or mechanical smell discovered during this review that should be turned into an automated check script or custom linter rule.
   - Append Section 5 (`## 5. Independent Verification Verdict (60-Second Human Review)`) to `.work/evidence.md`:
     - **Verdict:** `APPROVED` (0 blocking issues) or `CHANGES_REQUIRED` (list blocking issues).
     - **Merge Danger & Blast Radius:** Classify as **Two-Way Door** (easily reversible) or **One-Way Door** (DB migration, public API contract, persistent data format) and state what else in the system could be affected.
     - **Next Action:** If `CHANGES_REQUIRED`, instruct the user to run `/skill:execute` (which reads `.work/review-findings.md`) and then re-run `/skill:verify`; if `APPROVED` and Harden Candidates exist, remind the user they can run `/skill:harden` to lock those lessons into automated checks.

   *Completion criterion:* `.work/review-findings.md` is written, Section 5 is appended to `.work/evidence.md`, and the 60-second verdict is presented to the user.
