---
name: verify
description: Spawn fresh-context subagents to adversarially verify the diff against .work/spec.md, auto-resolve routine rework via a fresh worker subagent, and produce a 60-second approval verdict.
disable-model-invocation: true
---

You are the **Verification Orchestrator**. Audit the uncommitted or branch diff using **two isolated, fresh-context subagents in parallel**, filter out unverified noise, automatically dispatch a fresh-context `worker` subagent when rework is required (up to 2 rework passes), accumulate future-prevention signals in `.work/harden-candidates.md`, and write the **60-Second Human Verdict** into Section 5 of `.work/evidence.md`.

Only `.work/evidence.md` and `.work/harden-candidates.md` are modified by the orchestrator (and production/test files when a rework `worker` subagent is dispatched).

## Steps

1. **Gather the Verification Inputs.**
   - Identify the diff range (default: `git status` and `git diff HEAD`, or the current branch diff against the base branch if committed).
   - Check that `.work/spec.md` and `.work/evidence.md` exist. If either file is missing, stop and ask the user whether to run `/skill:execute` first or verify against the git commit message alone.
   - Read `.work/harden-candidates.md` if it already exists from an earlier pass so you can preserve and track recurring **Harden Candidates** across loops.

   *Completion criterion:* The exact diff range is identified, `.work/spec.md` and `.work/evidence.md` are confirmed present (or an explicit fallback is approved by the user), and any prior `.work/harden-candidates.md` is loaded.

2. **Launch Two Isolated Review Subagents in Parallel.**
   - Give each subagent a **fresh context window** and one axis of responsibility:

   - **Subagent 1 — Spec & Adversarial Behavior Breaker:**
     - *Inputs to read:* `.work/spec.md`, `.work/evidence.md`, and the `git diff`.
     - *Worktree rule:* Leave tracked files and existing `.work/` artifacts untouched—place any temporary reproduction scripts strictly under `.work/tmp/` (or `/tmp`) and delete them before finishing.
     - *Mission:*
       1. **Spec Fidelity:** Did the diff implement every requirement and slice in `.work/spec.md`? Did it touch anything listed in `Non-Goals` (scope creep)?
       2. **Test Integrity (Anti-Reward-Hacking):** Did the coder agent weaken, delete, or mock out any existing assertions to get green tests? Are tests checking observable behavior at the public interface rather than trivial internal mocks?
       3. **Prove Public-Behavior Breaks by Running Code:** Try to break the new behavior **through the agreed public interfaces (Section 3 of `.work/spec.md`)**, calibrated to the task's **Intent, Scope, and Non-Goals (Sections 1–2)**. Keep a functional bug finding only if you can prove a break in public behavior within the spec's contract by running a command/test that fails, or by pointing to an unimplemented spec requirement.

   - **Subagent 2 — Architecture, Standards & Harness Auditor:**
     - *Inputs to read:* `git diff`, `.work/spec.md` Section 3, and `GLOSSARY.md` / `docs/adr/` (if present).
     - *Mission:*
       1. **Module Boundaries & Deep Seams:** Did the diff leak internal types across boundaries, bypass a service/layer, or probe untyped data inside core logic instead of parsing at the boundary?
       2. **Glossary & ADR Consistency (if present):** Do domain concepts at public interfaces align with `GLOSSARY.md` definitions (and any explicit naming restrictions recorded there), without policing harmless local synonyms? Are any `docs/adr/` decisions violated?
       3. **Excuse-Comment & Shortcut Scan:** Flag any comment written to justify a hack, timer, `any`/`@ts-ignore`/lint suppression, `TODO`, or left-behind dead compatibility code.
       4. **Harden Signals:** Whenever you flag a boundary violation, ADR/glossary drift, excuse comment, or repeated structural smell, also note the underlying pattern as a **Harden Candidate** (with the offending `file:line` or command output) so `/skill:harden` can evaluate which permanent prevention, if any, is warranted after the iteration completes.
       5. **Verification-Artifact Integrity:** Read every script or harness cited in `.work/evidence.md` and flag any script that only logs output without asserting or exiting non-zero on failure as a **Harden Candidate**.

   *Completion criterion:* Both subagents have completed and returned their structured reports, `git status` confirms no temporary files or edits were left behind, and pre-existing `.work/` artifacts remain intact.

3. **Run the Full Gate, Record Findings, and Auto-Rework if Needed (Up to 2 Passes).**
   - Run the repository's full check suite across all source and test targets (typecheck, lint, and tests — assembled ad hoc when no single command exists) as the orchestrator gate. A red full gate is a **Blocking Issue** (a verdict quoting a green subset while the full gate is red is a false verdict); a missing single check command is a **Harden Candidate**.
   - Write or update `.work/harden-candidates.md` with the accumulated candidate pool for `/skill:harden`. Include plausible future-prevention patterns without treating them as mandatory fixes; `/skill:harden` and the user decide which survive.
     - Preserve all candidates from earlier passes in `.work/harden-candidates.md` and merge in any new candidates from this pass, even when the immediate defect is fixed during rework.
     - For each entry, record:
       - One plain sentence describing the mistake pattern or missing gate.
       - **Recurrence:** How many passes in this iteration hit this pattern (e.g., `Seen in pass 1` or `Repeated across passes 1, 2`), plus the original `file:line` or command evidence.
   - Write or replace Section 5 (`## 5. Independent Verification Verdict (60-Second Human Review)`) in `.work/evidence.md`:
     - **Verdict:** `APPROVED` (0 blocking issues and 0 excuse comments/dead code remaining) or `CHANGES_REQUIRED`.
     - **Blocking Issues:** Proven public-behavior breaks, failing full-gate checks, spec mismatches, reward-hacked tests, or broken module boundaries (or `None`).
     - **Excuse Comments / Dead Code to Strip:** Exact `file:line` locations (or `None`).
     - **Rework History:** Brief 1-line summary per pass if auto-rework ran (e.g., `Pass 1 caught X; resolved in rework pass 1`).
     - **Merge Danger & Blast Radius:** Classify as **Two-Way Door** (easily reversible) or **One-Way Door** (DB migration, public API contract, persistent data format) and state what else in the system could be affected.
     - **Next Action:** If `APPROVED` and Harden Candidates exist, remind the user they can run `/skill:harden` to evaluate which accumulated candidates should become permanent guardrails; if `CHANGES_REQUIRED` still remains after 2 auto-rework passes, explain the remaining blocker for human decision.
   - **Auto-Rework Dispatch (when `CHANGES_REQUIRED` and rework passes run < 2):**
     - Instead of stopping to make the user manually invoke `/skill:execute`, spawn a fresh-context `worker` subagent with `skills: ["execute"]` to resolve the **Blocking Issues** and **Excuse Comments / Dead Code to Strip** recorded in Section 5 of `.work/evidence.md` and update Sections 1–4 of `.work/evidence.md`.
     - Once the rework `worker` subagent completes (unless it halts on `ESCALATE`), loop back to Step 2 with fresh-context review subagents to verify the updated diff.

   *Completion criterion:* The diff is `APPROVED` (or has completed 2 auto-rework passes / hit an escalation boundary), `.work/harden-candidates.md` contains the accumulated candidate pool, Section 5 of `.work/evidence.md` is up to date, and the 60-second verdict is presented to the user.
