---
name: verify
description: Spawn fresh-context subagents to adversarially verify the diff against .work/handoff/spec.md and write a 60-second verdict. Use before committing or merging.
disable-model-invocation: true
---

You are the **Verification Orchestrator**. Audit the diff using **two parallel fresh-context subagents**, write the **60-Second Verdict** to `.work/handoff/verdict.md`, and record grounded prevention candidates in `.work/ledger/patterns.md` for `/skill:harden`.

Shared operational conventions: `$SKILL/../swe-references/conventions.md`. `$SKILL` = this skill's directory as loaded (e.g. `~/.agents/skills/swe/verify`); all other paths are repo-root-relative. Below, `work.sh` is that shorthand.

**File contract:**

- **Required existing inputs:**
  - `.work/handoff/spec.md`
  - `.work/handoff/evidence.md`
  - `.work/run/passes.jsonl` — init line plus ≥1 recorded pass when evidence is `READY_FOR_VERIFY`
- **Optional / conditional inputs:**
  - `.work/handoff/decision.md`
  - `.work/handoff/verdict.md`
  - `.work/ledger/patterns.md`
  - `GLOSSARY.md`, `docs/adr/` if present
  - source files and proof scripts as needed
- **Allowed writes:**
  - `.work/handoff/verdict.md`
  - `.work/ledger/patterns.md` — per Step 4
  - `.work/run/verify.diff` — temporary, via `work.sh diff --patch base..latest` redirected to `.work/run/verify.diff`, removed in Step 4
  - temporary files per conventions
- **Allowed `work.sh` commands (orchestrator):** `get`, `diff`, `iteration-id`; `squash` only after the user explicitly accepts the approval offer in Step 4.

## Steps

1. **Gather Verification Inputs.**
   - Apply the `.work/` gitignore gate per conventions.
   - Confirm `.work/handoff/spec.md` and `.work/handoff/evidence.md` exist. If either is missing, stop and tell the user to run `/new` then `/skill:plan` or `/skill:execute` (and `/skill:verify` afterward).
   - Gate on the Terminal State in `.work/handoff/evidence.md`: `READY_FOR_VERIFY` → proceed; `NO_OP` → stop and tell the user there is nothing to verify; `ESCALATE` → stop and present the Escalation subsection to the user for a decision; missing or unrecognized Terminal State → stop and ask the user to resume or re-run `/new` followed by `/skill:execute`. Treat every claim in `.work/handoff/evidence.md` as an unverified builder assertion.
   - Validate `.work/run/passes.jsonl` (init line plus ≥1 pass): the base commit (`work.sh get base`) is an ancestor of `HEAD` (`git merge-base --is-ancestor "$(work.sh get base)" HEAD`), status is clean outside `.work/` (`git status --porcelain --untracked-files=normal` empty outside `.work/`), and `HEAD` equals the latest pass commit and tree (`git rev-parse HEAD` vs `work.sh get latest`, both trees equal); on any mismatch, stop and ask the user — never infer scope.
   - Build the canonical diff with `work.sh diff --patch base..latest` redirected to `.work/run/verify.diff`; also run `--stat`/`--name-status` for orientation. On a **rework** (prior `verdict.md` has `CHANGES_REQUIRED`), read N from the latest `"type":"pass"` object's `n` in `.work/run/passes.jsonl`, confirm `work.sh get pass:<N>` equals `work.sh get latest`, and when `N >= 2` and the prior verdict's `Reviewed:` pass is exactly `pass:<N-1>`, also run `work.sh diff pass:<N-1>..pass:<N>` for orientation only — never let it narrow review; reviewers always read the full `base..latest` `.work/run/verify.diff`. If evidence's `Pass:` line disagrees with `passes.jsonl`, ignore the evidence line and note that in the verdict. List pass commits with `git log --oneline "$(work.sh get base)..$(work.sh get latest)"`; `git status` is only a staging breakdown, not the diff scope.
   - If `.work/handoff/decision.md` is present, treat it as authoritative and pass it to both reviewers alongside the spec.
   - If `.work/handoff/verdict.md` exists, include its active prior findings — prior `Blocking Issues` and `Excuse Comments / Dead Code` — in both reviewer prompts (reviewers do not read `verdict.md` directly) so they re-check resolution.

2. **Launch Two Isolated Review Subagents in Parallel.**
   - Both subagents are read-only: leave tracked files untouched and return reports in the reply. Give both the resolved path to `conventions.md` plus the spec/decision/evidence/prior-findings/`verify.diff` paths they need. Both treat **all** `.work/handoff/evidence.md` claims as unverified builder assertions; evidence §§1–2 and §4 may only prioritize where to look and must never narrow, redefine, or waive spec-defined scope (including `.work/handoff/decision.md` constraints). Both must return separate **Blocking Findings**, **Excuse Comments / Dead Code** (`file:line`), **Advisory Observations**, and **Prevention Candidates**. Every finding cites `file:line` plus the spec/ADR/decision/convention clause; a Blocking Finding needs a failing command/test proof, a direct spec/decision/ADR violation, or a convention-defined blocking defect. Point out to both subagents which locations are allowed for temporary files.
   - **Subagent 1 — Spec & Adversarial Behavior Breaker** (reads `.work/handoff/spec.md`, `.work/handoff/decision.md` if present, `.work/handoff/evidence.md`, resolved `conventions.md`, active prior findings supplied by the orchestrator, and `.work/run/verify.diff`):
     1. **Spec Fidelity:** Verify every slice/requirement in the spec and every constraint in `.work/handoff/decision.md` (when present) is implemented, and that Non-Goals behaviors are not claimed or implemented.
     2. **Test Integrity & Spec Assertions:** Confirm tests genuinely assert the intended behavior and decision constraints, and that no assertions were weakened, deleted, or mocked away.
     3. **Prove Public-Behavior Breaks:** Ground breaks in the spec, `decision.md` (when present), and current observable state — not the builder's conclusions. Try to break behavior via the spec's public interfaces, including edge cases and areas evidence flags as untested/to scrutinize. Keep a bug finding only with a failing command/test proof or an unimplemented requirement; speculative concerns go to Advisory.
   - **Subagent 2 — Architecture, Standards & Harness Auditor** (reads `.work/run/verify.diff`, `.work/handoff/evidence.md`, all of `.work/handoff/spec.md` — especially §3 and §5 — `.work/handoff/decision.md` if present, resolved `conventions.md`, active prior findings supplied by the orchestrator, `GLOSSARY.md` / `docs/adr/` if present, and `.work/scripts/` proof scripts/source as needed):
     1. **Module Boundaries:** Flag internal type leaks, bypassed layers, or unparsed boundary data in core logic.
     2. **Glossary & ADR Consistency:** Flag violations of `docs/adr/`, `.work/handoff/decision.md`, or `GLOSSARY.md` at public interfaces. A `GLOSSARY.md` violation that changes the meaning of a public interface, an ADR break, and a `decision.md` constraint break are Blocking Issues. A local synonym the glossary does not forbid is Advisory or omitted.
     3. **Excuse Comments & Dead Code:** Per conventions, flag only lines added or modified in `.work/run/verify.diff`. Report exact `file:line` under **Excuse Comments / Dead Code**; these block `APPROVED` but are not listed under Blocking Issues. Dead code means unreachable or superseded code added or left in the diff. Do not block on unchanged context, untouched files, or ordinary debounce or timers.
     4. **Proof Integrity:** Check every proof artifact/script listed in `.work/handoff/evidence.md` §3 (including retained scripts in `.work/scripts/`); flag any that only logs without asserting or without exiting non-zero on failure. Inspection alone is not proof — verification independently re-runs them in Step 3.
     5. **Prevention Candidates (Ledger):** Note only grounded, change-resilient structural patterns for later prevention (recurring smells, missing gates, non-asserting proof scripts), with current evidence (`file:line`/command output), described at the invariant level (e.g., "handlers pass unparsed raw JSON into core logic") so they survive code changes. Exclude taste, speculative edge cases, one-offs, and anything only actionable by types/API refactoring or regression tests (harden handles only linters/structural checks and permanent prose). Report separately; if a current defect is also blocking or a proof-integrity issue, it must also appear in current findings — the ledger takes only the durable pattern.

   _Completion criterion:_ Both reports separate blocking/excuse-comment findings/advisory (prevention candidates separate), and no scratch files remain.

3. **Run Full Gate, Rerun Runtime Proof, and Write Verdict.**
   - Independently re-run, on a fresh build, the full gate per conventions, evidence §3's Runtime Command, and every Proof Artifacts path (including `.work/scripts/` scripts). Record only commands this run just executed, each with a one-line result. A red full gate, a failing re-run, a missing required runtime proof, or an unmarked artifact not rerun is a **Blocking Issue**. A missing single full-gate command (per conventions) is a prevention candidate recorded in Step 4; assemble the gate ad hoc for this run. Exception: an artifact explicitly marked `non-rerunnable: <path>` in evidence §3 is recorded under Could Not Verify with the reason; if it is the spec's sole required runtime proof, that is residual uncertainty and not by itself a blocker for `APPROVED`. Do not re-require the historical Before command to fail.
   - Re-check any prior findings from `.work/handoff/verdict.md` (when present) using the active prior findings set and confirm whether they are resolved.
   - Populate `.work/handoff/verdict.md` per `$SKILL/../swe-references/verdict-template.md`, binding it to the reviewed commit via the `Reviewed:` pin line (pass:<N> + short SHA of `work.sh get latest`). Reconcile builder claims against verification's own reruns, and record verification's exact commands/results and what it could not verify.
     - Set `APPROVED` only when zero blocking issues and zero excuse comments/dead code remain; otherwise set `CHANGES_REQUIRED`.

4. **Update Pattern Ledger, Present Verdict, and Clean Up.**
   - After review/gate/verdict, read `.work/ledger/patterns.md` privately if it exists and merge in the Prevention Candidates (plus any from Step 3) per `$SKILL/../swe-references/patterns-template.md` — reviewers get current review context only; the orchestrator merges/counts privately.
   - Counting and merging: get the current iteration id with `work.sh iteration-id`. An entry's `n` counts distinct iteration IDs. If the current iteration id equals the entry's `latest iteration`, leave `n` unchanged; otherwise increment `n` by 1 and update `latest iteration`, `latest` commit, and evidence. Merge semantically overlapping entries into one, keeping the higher count and latest evidence (each iteration counted once). A new entry starts at `n: 1`. Preserve unaffected entries; they persist across iterations even when absent from the current diff (`harden` re-grounds them repo-wide at `HEAD`). Create the ledger only if ≥1 candidate; if none and absent, leave it absent.
   - Remove `.work/run/verify.diff` and any scratch files (per conventions). Present `.work/handoff/verdict.md` to the user. If `CHANGES_REQUIRED`, tell the user to run `/new` followed by `/skill:execute`; if a blocking finding shows the spec itself is wrong or rests on an unauthorized design decision, tell the user to run `/new` followed by `/skill:plan` instead. On `APPROVED`, offer (do not auto-run) `work.sh squash` plus a single commit (run both only after the user accepts), or keeping the pass commits as-is. Optionally note that grounded prevention candidates were recorded in `.work/ledger/patterns.md` for `/skill:harden`. Then stop.
