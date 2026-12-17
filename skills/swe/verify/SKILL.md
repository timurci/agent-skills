---
name: verify
description: Spawn fresh-context subagents to adversarially verify the diff against .work/handoff/spec.md, maintain cross-pass verification memory, and write a 60-second verdict.
disable-model-invocation: true
---

You are the **Verification Orchestrator**. Audit the diff using **two parallel fresh-context subagents**, maintain compact verification memory in `.work/memory/verify-memory.md` across passes, write the **60-Second Verdict** to `.work/handoff/verdict.md`, and write harden candidates to the separate `.work/handoff/harden-candidates.md` (consumed only by `/skill:harden` — never put them in the verdict, which `execute` reads).

**File contract:**
- **Required reads:**
  - `.work/handoff/spec.md` (or supplied review intent in fallback mode)
  - `.work/handoff/decision.md` if present — authoritative human escalation-resolution input (fields: Conflict, Decision, Constraints / Spec Impact, Decided By); include alongside spec in reviewer prompts/scope
  - `.work/handoff/evidence.md`
  - `.work/handoff/verdict.md` if present — active prior findings (supplied to reviewers by the orchestrator; reviewers do not read it directly)
  - `.work/run/base`
  - `.work/memory/verify-memory.md`
  - `.work/handoff/harden-candidates.md` if present — preserve candidates/recurrence counts across passes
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
   - Confirm `.work/handoff/spec.md` and `.work/handoff/evidence.md` exist. If either is missing, stop and ask the user whether to run `/new` followed by `/skill:execute` first or verify against supplied review intent (a direct task prompt or commit range).
     - **Fallback intent mode:** resolve a supplied commit range once to an immutable commit ID without printing it (`mkdir -p .work/run && git rev-parse --verify "<supplied-ref>^{commit}" > .work/run/base`); for a direct task with an existing `.work/run/base`, reuse and validate it. If `.work/handoff/spec.md` is missing, pass the user-supplied direct task prompt/requirements and/or commit subjects into the subagent prompt as the review intent; reviewers treat that text in place of `.work/handoff/spec.md` (if only `.work/handoff/evidence.md` is missing, keep using the existing spec). Fallback mode is still bound by §6 empirical proof requirements for `APPROVED` (see Step 3).
   - **Gate on the Terminal State in `.work/handoff/evidence.md`** (the sole authoritative pass outcome) when evidence exists: `READY_FOR_VERIFY` → proceed; `NO_OP` → stop and tell the user there is nothing to verify; `ESCALATE` → stop and present the Escalation subsection to the user for a decision; missing or unrecognized Terminal State → stop and ask the user to resume or re-run `/new` followed by `/skill:execute`. In fallback mode with evidence missing, proceed against the supplied intent as above. Treat every claim in `.work/handoff/evidence.md` as an unverified builder assertion.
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
   - If `.work/memory/verify-memory.md` exists and belongs to the same task/spec, load it alongside `.work/handoff/verdict.md` (when present) so reviewers know what was already cleared and which prior findings to re-check. Include the active prior findings from `.work/handoff/verdict.md` in both reviewer prompts (reviewers do not read `verdict.md` directly). Also load `.work/handoff/harden-candidates.md` if present and for the same task, so the orchestrator can preserve candidates and increment recurrence counts in Step 3 (do not pass it to the reviewers). Load `.work/handoff/decision.md` when present — it is authoritative human escalation-resolution input (Conflict, Decision, Constraints / Spec Impact, Decided By) — and include it in both reviewer prompts and scope alongside the spec (or fallback intent).

2. **Launch Two Isolated Review Subagents in Parallel.**
   - Both subagents treat **all** `.work/handoff/evidence.md` claims as unverified builder assertions. Evidence §§1–2 and §4 may only prioritize where to look and must never narrow, redefine, or waive the spec-defined scope (including `.work/handoff/decision.md` constraints when present). Both must return structured reports separating **Blocking Findings** (proven/spec-grounded only) from **Advisory Observations** (taste, speculative edge cases, optional follow-ups).
   - **Subagent 1 — Spec & Adversarial Behavior Breaker** (reads `.work/handoff/spec.md` or fallback intent, `.work/handoff/decision.md` if present, `.work/handoff/evidence.md`, `.work/memory/verify-memory.md` if present, active prior findings supplied by the orchestrator, and `.work/run/verify.diff` — the canonical diff including untracked files; leaves tracked files untouched and cleans up any temp scripts in `.work/tmp/` or `/tmp`):
     1. **Spec Fidelity:** Verify every slice/requirement in the spec (or fallback intent) and every constraint in `.work/handoff/decision.md` (when present) is implemented and `Non-Goals`/scope exclusions were not touched.
     2. **Test Integrity & Spec Assertions:** Confirm the tests genuinely assert the intended behavior in the spec (or fallback intent) and decision constraints, and that no assertions were weakened, deleted, or mocked away to fake green tests.
     3. **Prove Public-Behavior Breaks:** Ground behavior-breaking scope in the spec, `.work/handoff/decision.md` (when present), and current observable state — not the builder's conclusions. Evidence §§1–2 and §4 are focus hints only, never a scope limit. Attempt to break behavior through the spec's public interfaces, including plausible edge cases and any areas evidence flags as untested or to scrutinize. Keep a functional bug finding only if you prove a break with a failing command/test or point to an unimplemented requirement; place speculative concerns in Advisory.
   - **Subagent 2 — Architecture, Standards & Harness Auditor** (reads `.work/run/verify.diff`, `.work/handoff/evidence.md`, `.work/handoff/spec.md` Section 3 or fallback intent, `.work/handoff/decision.md` if present, `.work/memory/verify-memory.md` if present, active prior findings supplied by the orchestrator, `GLOSSARY.md` / `docs/adr/` if present):
     1. **Module Boundaries:** Flag internal type leaks, bypassed layers, or unparsed boundary data in core logic.
     2. **Glossary & ADR Consistency:** Flag violations of `docs/adr/`, `.work/handoff/decision.md`, or `GLOSSARY.md` definitions/restrictions at public interfaces (without policing harmless local synonyms).
     3. **Excuse Comments & Dead Code:** Flag hacks, timers, `any`/`@ts-ignore`/lint suppressions, `TODO`s, or leftover legacy code.
     4. **Proof Integrity:** Check every proof artifact/script listed in `.work/handoff/evidence.md` §3 (including retained scripts in `.work/scripts/`); flag any that only log without asserting / exiting non-zero on failure. Inspection alone is not enough — verification independently re-runs them in Step 3.
     5. **Harden Candidates:** Note any recurring structural smell, missing gate, or non-asserting proof script (with `file:line` or command output) for `.work/handoff/harden-candidates.md`.

   *Completion criterion:* Both subagents have returned structured reports separating blocking findings from advisory observations, and no leftover temp scripts remain in `.work/tmp/` or `/tmp`.

3. **Run Full Gate, Rerun Runtime Proof, Update Memory, and Write Verdict & Harden Candidates.**
   - Run the repository's full check suite (`typecheck`, `lint`, `test` — assembled ad hoc if no single command exists). A red full gate is a **Blocking Issue**; a missing unified check command is a **Harden Candidate** for `.work/handoff/harden-candidates.md`.
   - Independently re-run every retained runtime proof artifact/script from `.work/scripts/` listed in `.work/handoff/evidence.md` §3 Proof Artifacts against the real built artifact in a fresh run, and record the exact commands and one-line results in the verdict. A failing re-run or missing required runtime proof is a **Blocking Issue**; if a retained artifact cannot be re-run, record why and the uncertainty explicitly and do not treat builder-reported results as proof.
   - **Fallback mode:** Supplied review intent/commit range can still be reviewed, but `APPROVED` is allowed only if equivalent Before/After empirical proof and an independently executed runtime artifact proof are established and recorded in `Commands & Evidence Executed`. Otherwise set `CHANGES_REQUIRED` with the missing proof as a **Blocking Issue** and state the uncertainty explicitly under `Could Not Verify / Residual Uncertainty`. Never silently waive §6 proof requirements.
   - Revisit any prior findings from `.work/handoff/verdict.md` (when present) and prior pass history in `.work/memory/verify-memory.md` to confirm whether they are resolved.
   - Update `.work/memory/verify-memory.md` per [`../swe-references/verify-memory-template.md`](../swe-references/verify-memory-template.md): initialize it at `Passes: 1` if absent or from another task, otherwise increment `Passes`; prune resolved findings to one-line pass-log summaries and record newly verified/cleared slices, interfaces, and edge cases; append a `Pass Log` line.
   - Populate all fields of `.work/handoff/verdict.md` per [`../swe-references/verdict-template.md`](../swe-references/verdict-template.md) — Verdict, Blocking Issues, Advisory (Non-Blocking), Excuse Comments / Dead Code, Commands & Evidence Executed, Could Not Verify / Residual Uncertainty, and Merge Danger & Blast Radius. The verdict must summarize/reconcile evidence (builder claims versus verification's own reruns) rather than being a bare pass/fail stamp, including verification's own commands and what it could not verify.
     - Only proven/spec-grounded issues belong in **Blocking Issues**: behavior breaks, failing full gate, spec/decision mismatches, reward-hacked tests, broken module boundaries/ADRs, or missing required proof. Taste, speculative edge cases, and optional follow-ups go in **Advisory (Non-Blocking)** and never cause `CHANGES_REQUIRED`.
     - Keep **Excuse Comments / Dead Code** gating. Set `APPROVED` only when zero blocking issues and zero excuse comments/dead code remain; otherwise set `CHANGES_REQUIRED`. Keep harden candidates only in `.work/handoff/harden-candidates.md`, never in the verdict.
   - Write/update `.work/handoff/harden-candidates.md` per [`../swe-references/harden-candidates-template.md`](../swe-references/harden-candidates-template.md): preserve prior candidates for the same task across passes, incrementing the recurrence count when a pattern repeats; initialize the Task line if the file is absent or belongs to another task; write "None" when there are no candidates.
   - Present the final verdict (`.work/handoff/verdict.md`) to the user (if `CHANGES_REQUIRED`, tell the user to run `/new` followed by `/skill:execute`; if `.work/handoff/harden-candidates.md` has candidates, mention optional `/new` followed by `/skill:harden`) and remove `.work/run/verify.diff`.
