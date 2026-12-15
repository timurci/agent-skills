---
name: verify
description: Spawn fresh-context subagents to adversarially verify the diff against .work/handoff/spec.md, maintain cross-pass verification memory, and write a 60-second verdict.
disable-model-invocation: true
---

You are the **Verification Orchestrator**. Audit the diff using **two parallel fresh-context subagents**, maintain compact verification memory in `.work/memory/verify-memory.md` across passes, write the **60-Second Verdict** to `.work/handoff/verdict.md`, and write harden candidates to the separate `.work/handoff/harden-candidates.md` (consumed only by `/skill:harden` — never put them in the verdict, which `execute` reads).

**File contract:**
- **Required reads:**
  - `.work/handoff/spec.md` (or supplied review intent in fallback mode)
  - `.work/handoff/evidence.md`
  - `.work/run/base`
  - `.work/memory/verify-memory.md`
  - `.work/handoff/harden-candidates.md` if present — preserve candidates/recurrence counts across passes (orchestrator only; not passed to reviewers)
  - `.work/run/verify.diff` — temporary review diff
  - `GLOSSARY.md`, `docs/adr/`
  - source files and proof scripts as needed
- **Allowed writes:**
  - `.work/handoff/verdict.md`
  - `.work/handoff/harden-candidates.md` per [`../swe-references/harden-candidates-template.md`](../swe-references/harden-candidates-template.md)
  - `.work/memory/verify-memory.md`
  - `.work/run/verify.diff`, `.work/run/verify.index` — temporary
  - `.work/run/base` — only when resolving a supplied commit range in fallback mode
  - temporary review scripts under `.work/tmp/` or `/tmp` (removed before returning)

## Steps

1. **Gather Verification Inputs.**
   - Confirm `.work/` is gitignored (`git check-ignore -q .work/`); if not, stop and ask the user to add `.work/` to `.gitignore` before creating run state or diffs.
   - Confirm `.work/handoff/spec.md` and `.work/handoff/evidence.md` exist. If either is missing, stop and ask the user whether to run `/skill:execute` first or verify against supplied review intent (a direct task prompt or commit range).
     - **Fallback intent mode:** resolve a supplied commit range once to an immutable commit ID without printing it (`mkdir -p .work/run && git rev-parse --verify "<supplied-ref>^{commit}" > .work/run/base`); for a direct task with an existing `.work/run/base`, reuse and validate it. If `.work/handoff/spec.md` is missing, pass the user-supplied direct task prompt/requirements and/or commit subjects into the subagent prompt as the review intent; reviewers treat that text in place of `.work/handoff/spec.md` (if only `.work/handoff/evidence.md` is missing, keep using the existing spec).
   - **Gate on the Terminal State in `.work/handoff/evidence.md`** (the sole authoritative pass outcome) when evidence exists: `READY_FOR_VERIFY` → proceed; `NO_OP` → stop and tell the user there is nothing to verify; `ESCALATE` → stop and present the Escalation subsection to the user for a decision; missing or unrecognized Terminal State → stop and ask the user to resume or re-run `/skill:execute`. In fallback mode with evidence missing, proceed against the supplied intent as above.
   - Require `.work/run/base` and validate it without printing the commit ID (`grep -Eq '^[0-9a-f]{40}([0-9a-f]{24})?$' .work/run/base && git cat-file -e "$(cat .work/run/base)^{commit}" && git merge-base --is-ancestor "$(cat .work/run/base)" HEAD`). If it is missing, symbolic, or not an ancestor of `HEAD`, stop and ask the user; do not infer the diff from `git status` or the current `HEAD`.
   - Build the canonical diff including untracked additions through a temporary index, so new source/test files are reviewed, then remove the temporary index:
     ```bash
     mkdir -p .work/run && rm -f .work/run/verify.index .work/run/verify.diff
     GIT_INDEX_FILE=.work/run/verify.index git read-tree "$(cat .work/run/base)" \
       && GIT_INDEX_FILE=.work/run/verify.index git add -A \
       && GIT_INDEX_FILE=.work/run/verify.index git diff --cached "$(cat .work/run/base)" > .work/run/verify.diff \
       && rm -f .work/run/verify.index
     ```
     List commits with `git log --oneline "$(cat .work/run/base)"..HEAD`. `git status` is only a staging breakdown, not the diff scope.
   - If `.work/memory/verify-memory.md` exists and belongs to the same task/spec, load it alongside `.work/handoff/verdict.md` so reviewers know what was already cleared and which prior findings to re-check. Include the active prior findings from `.work/handoff/verdict.md` in both reviewer prompts (reviewers do not read `verdict.md` directly). Also load `.work/handoff/harden-candidates.md` if present and for the same task, so the orchestrator can preserve candidates and increment recurrence counts in Step 3 (do not pass it to the reviewers).

2. **Launch Two Isolated Review Subagents in Parallel.**
   - **Subagent 1 — Spec & Adversarial Behavior Breaker** (reads `.work/handoff/spec.md` or fallback intent, `.work/handoff/evidence.md`, `.work/memory/verify-memory.md` if present, active prior findings supplied by the orchestrator, and `.work/run/verify.diff` — the canonical diff including untracked files; leaves tracked files untouched and cleans up any temp scripts in `.work/tmp/` or `/tmp`):
     1. **Spec Fidelity:** Verify every slice/requirement in the spec (or fallback intent) is implemented and `Non-Goals`/scope exclusions were not touched.
     2. **Test Integrity & Spec Assertions:** Confirm the tests genuinely assert the intended behavior in the spec (or fallback intent), and that no assertions were weakened, deleted, or mocked away to fake green tests.
     3. **Prove Public-Behavior Breaks:** Attempt to break behavior through the spec's public interfaces within the evidence's scope (§§1–2) and any areas evidence §4 flags as untested or to scrutinize, including plausible edge cases. Keep a functional bug finding only if you prove a break with a failing command/test or point to an unimplemented requirement.
   - **Subagent 2 — Architecture, Standards & Harness Auditor** (reads `.work/run/verify.diff`, `.work/handoff/evidence.md`, `.work/handoff/spec.md` Section 3 or fallback intent, `.work/memory/verify-memory.md` if present, active prior findings supplied by the orchestrator, `GLOSSARY.md` / `docs/adr/` if present):
     1. **Module Boundaries:** Flag internal type leaks, bypassed layers, or unparsed boundary data in core logic.
     2. **Glossary & ADR Consistency:** Flag violations of `docs/adr/` or `GLOSSARY.md` definitions/restrictions at public interfaces (without policing harmless local synonyms).
     3. **Excuse Comments & Dead Code:** Flag hacks, timers, `any`/`@ts-ignore`/lint suppressions, `TODO`s, or leftover legacy code.
     4. **Proof Integrity:** Check every script in `.work/handoff/evidence.md`; flag any that only log without asserting / exiting non-zero on failure.
     5. **Harden Candidates:** Note any recurring structural smell, missing gate, or non-asserting proof script (with `file:line` or command output) for `.work/handoff/harden-candidates.md`, which only `/skill:harden` consumes.

   *Completion criterion:* Both subagents have returned structured reports and no leftover temp scripts remain in `.work/tmp/` or `/tmp`.

3. **Run Full Gate, Update Memory, and Write Verdict & Harden Candidates.**
   - Run the repository's full check suite (`typecheck`, `lint`, `test` — assembled ad hoc if no single command exists). A red full gate is a **Blocking Issue**; a missing unified check command is a **Harden Candidate** for `.work/handoff/harden-candidates.md`.
   - Revisit any prior findings from `.work/handoff/verdict.md` (when present) and prior pass history in `.work/memory/verify-memory.md` to confirm whether they are resolved.
   - Update `.work/memory/verify-memory.md` per [`../swe-references/verify-memory-template.md`](../swe-references/verify-memory-template.md): initialize it at `Passes: 1` if absent or from another task, otherwise increment `Passes`; prune resolved findings to one-line pass-log summaries and record newly verified/cleared slices, interfaces, and edge cases; append a `Pass Log` line. Current verdict status and open findings live authoritatively in `.work/handoff/verdict.md` — do not copy its payload here; the Pass Log keeps only one-line historical summaries.
   - Populate `.work/handoff/verdict.md` per [`../swe-references/verdict-template.md`](../swe-references/verdict-template.md) — verdict status, Blocking Issues, Excuse Comments/Dead Code, and Merge Danger only (never harden candidates; `execute` does not read them). Set `APPROVED` only when zero blocking issues and zero excuse comments/dead code remain; otherwise set `CHANGES_REQUIRED`.
   - Write/update `.work/handoff/harden-candidates.md` per [`../swe-references/harden-candidates-template.md`](../swe-references/harden-candidates-template.md): preserve prior candidates for the same task across passes, incrementing the recurrence count when a pattern repeats; initialize the Task line if the file is absent or belongs to another task; write "None" when there are no candidates. This file is consumed only by `/skill:harden`.
   - Present the final verdict (`.work/handoff/verdict.md`) to the user (if `CHANGES_REQUIRED`, tell the user to run `/skill:execute`; if `.work/handoff/harden-candidates.md` has candidates, mention optional `/skill:harden`) and remove `.work/run/verify.diff`.
