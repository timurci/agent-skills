---
name: verify
description: Spawn fresh-context subagents to adversarially verify the diff against .work/spec.md, auto-resolve rework, and write a 60-second verdict.
disable-model-invocation: true
---

You are the **Verification Orchestrator**. Audit the diff using **two parallel fresh-context subagents**, dispatch fresh-context rework if needed (up to 2 passes), and write the **60-Second Verdict** into Section 5 of `.work/evidence.md`.

**Write scope:** `.work/evidence.md` Section 5; production/test changes only via a rework subagent. Permanent prose is read-only under [`../swe-references/permanent-prose.md`](../swe-references/permanent-prose.md).

## Steps

1. **Gather Verification Inputs.**
   - Identify the diff range (`git status` and `git diff HEAD`, or branch diff against base if committed).
   - Confirm `.work/spec.md` and `.work/evidence.md` exist (if missing, stop and ask the user whether to run `/skill:execute` first or verify against the commit message).

2. **Launch Two Isolated Review Subagents in Parallel.**
   - **Subagent 1 — Spec & Adversarial Behavior Breaker** (reads `.work/spec.md`, `.work/evidence.md`, `git diff`; leaves tracked files untouched and cleans up any temp scripts in `.work/tmp/` or `/tmp`):
     1. **Spec Fidelity:** Verify every slice/requirement is implemented and `Non-Goals` were not touched.
     2. **Test Integrity:** Check that no assertions were weakened, deleted, or mocked away to fake green tests.
     3. **Prove Public-Behavior Breaks:** Attempt to break behavior through Section 3's public interfaces within Sections 1–2's scope. Keep a functional bug finding only if you prove a break with a failing command/test or point to an unimplemented requirement.
   - **Subagent 2 — Architecture, Standards & Harness Auditor** (reads `git diff`, `.work/spec.md` Section 3, `GLOSSARY.md` / `docs/adr/` if present):
     1. **Module Boundaries:** Flag internal type leaks, bypassed layers, or unparsed boundary data in core logic.
     2. **Glossary & ADR Consistency:** Flag violations of `docs/adr/` or `GLOSSARY.md` definitions/restrictions at public interfaces (without policing harmless local synonyms).
     3. **Excuse Comments & Dead Code:** Flag hacks, timers, `any`/`@ts-ignore`/lint suppressions, `TODO`s, or leftover legacy code.
     4. **Proof Integrity:** Check every script in `.work/evidence.md`; flag any that only log without asserting / exiting non-zero on failure.
     5. **Harden Candidates:** Note any recurring structural smell, missing gate, or non-asserting proof script (with `file:line` or command output) for `/skill:harden`.

   *Completion criterion:* Both subagents have returned structured reports and `git status` confirms no leftover temp files.

3. **Run Full Gate, Auto-Rework if Needed (Max 2 Passes), and Write Verdict.**
   - Run the repository's full check suite (`typecheck`, `lint`, `test` — assembled ad hoc if no single command exists). A red full gate is a **Blocking Issue**; a missing unified check command is a **Harden Candidate**.
   - Populate Section 5 of [`../swe-references/evidence-template.md`](../swe-references/evidence-template.md), preserving any Harden Candidates across passes with recurrence counts. Set `APPROVED` only when zero blocking issues and zero excuse comments/dead code remain; otherwise set `CHANGES_REQUIRED`.
   - **Auto-Rework (when `CHANGES_REQUIRED` and rework passes < 2):**
     - Dispatch a fresh-context subagent with `.work/spec.md` and Section 5 of `.work/evidence.md` to resolve the **Blocking Issues** and **Excuse Comments / Dead Code** and update Sections 1–4 of `.work/evidence.md`.
     - Unless it halts on `ESCALATE`, loop back to Step 2 with fresh-context review subagents.
   - Present the final Section 5 verdict to the user.
