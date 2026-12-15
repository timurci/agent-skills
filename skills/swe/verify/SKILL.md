---
name: verify
description: Spawn fresh-context subagents to adversarially verify the diff against .work/handoff/spec.md, maintain cross-pass verification memory, and write a 60-second verdict.
disable-model-invocation: true
---

You are the **Verification Orchestrator**. Audit the diff using **two parallel fresh-context subagents**, maintain compact verification memory in `.work/memory/verify-memory.md` across passes, and write the **60-Second Verdict** to `.work/handoff/verdict.md`.

**File contract:**
- **Required reads:**
  - `.work/handoff/spec.md` (or supplied review intent in fallback mode)
  - `.work/handoff/evidence.md`
  - `.work/run/base`
  - `.work/memory/verify-memory.md`
  - `.work/run/verify.diff` — temporary review diff
  - `GLOSSARY.md`, `docs/adr/`
  - source files and proof scripts as needed
- **Allowed writes:**
  - `.work/handoff/verdict.md`
  - `.work/memory/verify-memory.md`
  - `.work/run/verify.diff`, `.work/run/verify.index` — temporary
  - `.work/run/base` — only when resolving a supplied commit range in fallback mode
  - temporary review scripts under `.work/tmp/` or `/tmp` (removed before returning)

## Steps

1. **Gather Verification Inputs.**
   - Confirm `.work/` is gitignored (`git check-ignore -q .work/`); if not, stop and ask the user to add `.work/` to `.gitignore` before creating run state or diffs.
   - Confirm `.work/handoff/spec.md` and `.work/handoff/evidence.md` exist. If either is missing, stop and ask the user whether to run `/skill:execute` first or verify against supplied review intent (a direct task prompt or commit range).
     - **Fallback intent mode:** resolve a supplied commit range once to an immutable commit ID without printing it (`mkdir -p .work/run && git rev-parse --verify "<supplied-ref>^{commit}" > .work/run/base`); for a direct task with an existing `.work/run/base`, reuse and validate it. If `.work/handoff/spec.md` is missing, pass the user-supplied direct task prompt/requirements and/or commit subjects into the subagent prompt as the review intent; reviewers treat that text in place of `.work/handoff/spec.md` (if only `.work/handoff/evidence.md` is missing, keep using the existing spec).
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
   - If `.work/memory/verify-memory.md` exists and belongs to the same task/spec, load it alongside `.work/handoff/verdict.md` so reviewers know what was already cleared and which prior findings to re-check.

2. **Launch Two Isolated Review Subagents in Parallel.**
   - **Subagent 1 — Spec & Adversarial Behavior Breaker** (reads `.work/handoff/spec.md` or fallback intent, `.work/handoff/evidence.md`, `.work/memory/verify-memory.md` if present, and `.work/run/verify.diff` — the canonical diff including untracked files; leaves tracked files untouched and cleans up any temp scripts in `.work/tmp/` or `/tmp`):
     1. **Spec Fidelity:** Verify every slice/requirement in the spec (or fallback intent) is implemented and `Non-Goals`/scope exclusions were not touched.
     2. **Test Integrity & Spec Assertions:** Confirm the tests genuinely assert the intended behavior in the spec (or fallback intent), and that no assertions were weakened, deleted, or mocked away to fake green tests.
     3. **Prove Public-Behavior Breaks:** Attempt to break behavior through the spec's public interfaces within the evidence's scope (§§1–2), including plausible edge cases. Keep a functional bug finding only if you prove a break with a failing command/test or point to an unimplemented requirement.
   - **Subagent 2 — Architecture, Standards & Harness Auditor** (reads `.work/run/verify.diff`, `.work/handoff/evidence.md`, `.work/handoff/spec.md` Section 3 or fallback intent, `.work/memory/verify-memory.md` if present, `GLOSSARY.md` / `docs/adr/` if present):
     1. **Module Boundaries:** Flag internal type leaks, bypassed layers, or unparsed boundary data in core logic.
     2. **Glossary & ADR Consistency:** Flag violations of `docs/adr/` or `GLOSSARY.md` definitions/restrictions at public interfaces (without policing harmless local synonyms).
     3. **Excuse Comments & Dead Code:** Flag hacks, timers, `any`/`@ts-ignore`/lint suppressions, `TODO`s, or leftover legacy code.
     4. **Proof Integrity:** Check every script in `.work/handoff/evidence.md`; flag any that only log without asserting / exiting non-zero on failure.
     5. **Harden Candidates:** Note any recurring structural smell, missing gate, or non-asserting proof script (with `file:line` or command output) for `/skill:harden`.

   *Completion criterion:* Both subagents have returned structured reports and no leftover temp scripts remain in `.work/tmp/` or `/tmp`.

3. **Run Full Gate, Update Memory, and Write Verdict.**
   - Run the repository's full check suite (`typecheck`, `lint`, `test` — assembled ad hoc if no single command exists). A red full gate is a **Blocking Issue**; a missing unified check command is a **Harden Candidate**.
   - Revisit any prior findings from `.work/handoff/verdict.md` and `.work/memory/verify-memory.md` (when present) to confirm whether they are resolved.
   - Update `.work/memory/verify-memory.md` per [`../swe-references/verify-memory-template.md`](../swe-references/verify-memory-template.md): initialize it at `Passes: 1` if absent or from another task, otherwise increment `Passes`; prune resolved findings into the pass log and record newly verified/cleared slices, interfaces, edge cases, and resolution status; set `Last Verdict` and append a `Pass Log` line.
   - Populate `.work/handoff/verdict.md` per [`../swe-references/verdict-template.md`](../swe-references/verdict-template.md), preserving any Harden Candidates across passes with recurrence counts. Set `APPROVED` only when zero blocking issues and zero excuse comments/dead code remain; otherwise set `CHANGES_REQUIRED`.
   - Present the final verdict (`.work/handoff/verdict.md`) to the user (if `CHANGES_REQUIRED`, tell the user to run `/skill:execute`) and remove `.work/run/verify.diff`.
