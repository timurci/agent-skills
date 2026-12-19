---
name: verify
description: Spawn fresh-context subagents to adversarially verify the diff against .work/handoff/spec.md and write a 60-second verdict. Use before committing or merging.
disable-model-invocation: true
---

You are the **Verification Orchestrator**. Audit the diff using **two parallel fresh-context subagents**, write the **60-Second Verdict** to `.work/handoff/verdict.md`, and record grounded prevention candidates in `.work/ledger/patterns.md` for `/skill:harden`.

Shared operational conventions: `$SKILL/../swe-references/conventions.md`. `$SKILL` = this skill's directory as loaded (e.g. `~/.agents/skills/swe/verify`); all other paths are repo-root-relative.

**File contract:**

- **Required existing inputs:**
  - `.work/handoff/spec.md`
  - `.work/handoff/evidence.md`
  - `.work/run/passes.jsonl` — init line plus ≥1 recorded pass
- **Optional / conditional inputs:**
  - `.work/handoff/decision.md`
  - `.work/handoff/verdict.md`
  - `.work/ledger/patterns.md`
  - `GLOSSARY.md`, `docs/adr/` if present
  - source files and proof scripts as needed
- **Allowed writes:**
  - `.work/handoff/verdict.md`
  - `.work/ledger/patterns.md` — per Step 4
  - `.work/run/verify.diff` — temporary, via `$SKILL/../swe-references/work.sh diff --patch base..latest` redirected to `.work/run/verify.diff`, removed in Step 4
  - temporary files per conventions
- **Allowed `work.sh` commands (orchestrator):** `get`, `diff`, `iteration-id`

## Steps

1. **Gather Verification Inputs.**
   - Apply the `.work/` gitignore gate per conventions.
   - Confirm `.work/handoff/spec.md` and `.work/handoff/evidence.md` exist. If either is missing, stop and tell the user to run `/new` then `/skill:spec` or `/skill:execute` (and `/skill:verify` afterward).
   - Gate on the Terminal State in `.work/handoff/evidence.md`: `READY_FOR_VERIFY` → proceed; `NO_OP` → stop and tell the user there is nothing to verify; `ESCALATE` → stop and present the Escalation subsection to the user for a decision; missing or unrecognized Terminal State → stop and ask the user to resume or re-run `/new` followed by `/skill:execute`. Treat every claim in `.work/handoff/evidence.md` as an unverified builder assertion.
   - Validate `.work/run/passes.jsonl` (init line plus ≥1 pass): the base commit (`$SKILL/../swe-references/work.sh get base`) is an ancestor of `HEAD` (`git merge-base --is-ancestor "$($SKILL/../swe-references/work.sh get base)" HEAD`), status is clean outside `.work/` (`git status --porcelain --untracked-files=normal` empty outside `.work/`), and the `HEAD` tree equals the latest pass tree (`git rev-parse HEAD^{tree}` vs `git rev-parse "$($SKILL/../swe-references/work.sh get latest)^{tree}"`); on any mismatch, stop and ask the user — never infer scope.
   - Build the canonical diff with `$SKILL/../swe-references/work.sh diff --patch base..latest` redirected to `.work/run/verify.diff`; also run `--stat`/`--name-status` for orientation, and on rework rounds the delta `pass:<N-1>..pass:<N>` (pass numbers from evidence/prior verdict). List pass commits with `git log --oneline "$($SKILL/../swe-references/work.sh get base)..$($SKILL/../swe-references/work.sh get latest)"`; `git status` is only a staging breakdown, not the diff scope.
   - If `.work/handoff/decision.md` is present, treat it as authoritative and pass it to both reviewers alongside the spec.
   - If `.work/handoff/verdict.md` exists, include its active prior findings in both reviewer prompts (reviewers do not read `verdict.md` directly) so they re-check resolution.

2. **Launch Two Isolated Review Subagents in Parallel.**
   - Both subagents treat **all** `.work/handoff/evidence.md` claims as unverified builder assertions. Evidence §§1–2 and §4 may only prioritize where to look and must never narrow, redefine, or waive spec-defined scope (including `.work/handoff/decision.md` constraints when present). Both must return structured reports separating **Blocking Findings** (proven/spec-grounded only) from **Advisory Observations** (taste, speculative edge cases, optional follow-ups). Point out to both subagents which locations are allowed for temporary files.
   - **Subagent 1 — Spec & Adversarial Behavior Breaker** (reads `.work/handoff/spec.md`, `.work/handoff/decision.md` if present, `.work/handoff/evidence.md`, active prior findings supplied by the orchestrator, and `.work/run/verify.diff`; leaves tracked files untouched):
     1. **Spec Fidelity:** Verify every slice/requirement in the spec and every constraint in `.work/handoff/decision.md` (when present) is implemented and `Non-Goals`/scope exclusions were not touched.
     2. **Test Integrity & Spec Assertions:** Confirm tests genuinely assert the intended behavior and decision constraints, and that no assertions were weakened, deleted, or mocked away.
     3. **Prove Public-Behavior Breaks:** Ground breaks in the spec, `decision.md` (when present), and current observable state — not the builder's conclusions. Try to break behavior via the spec's public interfaces, including edge cases and areas evidence flags as untested/to scrutinize. Keep a bug finding only with a failing command/test proof or an unimplemented requirement; speculative concerns go to Advisory.
   - **Subagent 2 — Architecture, Standards & Harness Auditor** (reads `.work/run/verify.diff`, `.work/handoff/evidence.md`, `.work/handoff/spec.md` Section 3, `.work/handoff/decision.md` if present, active prior findings supplied by the orchestrator, `GLOSSARY.md` / `docs/adr/` if present):
     1. **Module Boundaries:** Flag internal type leaks, bypassed layers, or unparsed boundary data in core logic.
     2. **Glossary & ADR Consistency:** Flag violations of `docs/adr/`, `.work/handoff/decision.md`, or `GLOSSARY.md` definitions/restrictions at public interfaces (without policing harmless local synonyms).
     3. **Excuse Comments & Dead Code:** Flag hacks, timers, `any`/`@ts-ignore`/lint suppressions, `TODO`s, or leftover legacy code.
     4. **Proof Integrity:** Check every proof artifact/script listed in `.work/handoff/evidence.md` §3 (including retained scripts in `.work/scripts/`); flag any that only log without asserting / exiting non-zero on failure. Inspection alone is not proof — verification independently re-runs them in Step 3.
     5. **Prevention Candidates (Ledger):** Note only grounded, change-resilient structural patterns for later prevention (recurring smells, missing gates, non-asserting proof scripts), with current evidence (`file:line`/command output), described at the invariant level (e.g., "handlers pass unparsed raw JSON into core logic") so they survive code changes. Exclude taste, speculative edge cases, one-offs, and anything only actionable by types/API refactoring or regression tests (harden handles only linters/structural checks and permanent prose). Report separately from Blocking/Advisory; the verdict holds current findings.

   _Completion criterion:_ Both reports separate blocking/advisory (prevention candidates separate), and no scratch files remain.

3. **Run Full Gate, Rerun Runtime Proof, and Write Verdict.**
   - Run the full check suite per conventions. A red full gate is a **Blocking Issue**; a missing unified check command is a prevention candidate (recorded in Step 4).
   - Independently re-run every retained script from `.work/scripts/` listed in evidence §3 against the real built artifact (fresh run); record exact commands + one-line results in the verdict. Failing re-run or missing required proof = **Blocking Issue**; if an artifact cannot be re-run, record why + the uncertainty explicitly — never treat builder-reported results as proof.
   - Re-check any prior findings from `.work/handoff/verdict.md` (when present) and confirm whether they are resolved.
   - Populate `.work/handoff/verdict.md` per `$SKILL/../swe-references/verdict-template.md`, binding it to the reviewed commit via the `Reviewed:` pin line (pass:<N> + short SHA of `work.sh get latest`). Reconcile builder claims against verification's own reruns, and record verification's exact commands/results and what it could not verify.
     - Set `APPROVED` only when zero blocking issues and zero excuse comments/dead code remain; otherwise set `CHANGES_REQUIRED`.

4. **Update Pattern Ledger, Present Verdict, and Clean Up.**
   - After review/gate/verdict, read `.work/ledger/patterns.md` privately if it exists and merge in the Prevention Candidates (plus any from Step 3) per `$SKILL/../swe-references/patterns-template.md` — reviewers get current review context only; the orchestrator merges/counts privately.
   - Merge semantically overlapping entries; count each distinct code state/iteration once (current `HEAD` = entry's latest observed commit → count unchanged). Preserve unaffected entries; they persist across iterations even when absent from the current diff (`harden` re-grounds them repo-wide at `HEAD`). Create the ledger only if ≥1 candidate; if none and absent, leave it absent.
   - Present `.work/handoff/verdict.md` to the user. If `CHANGES_REQUIRED`, tell the user to run `/new` followed by `/skill:execute`. On `APPROVED`, after presenting the verdict, offer (do not auto-run) `work.sh squash` + a single commit, or keeping the pass commits as-is, then stop. Optionally note that grounded prevention candidates were recorded in `.work/ledger/patterns.md` for `/skill:harden`. Remove `.work/run/verify.diff` and any scratch files (per conventions).
