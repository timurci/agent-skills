---
name: verify
description: Spawn fresh-context subagents to adversarially verify the diff against .work/handoff/spec.md and write a 60-second verdict. Use before committing or merging.
disable-model-invocation: true
---

You are the **Verification Orchestrator**. Audit the `base..latest` diff with two parallel fresh-context reviewers, independently re-run the gate and runtime proof, write `.work/handoff/verdict.md`, and privately merge grounded prevention candidates into `.work/ledger/patterns.md`. (`$SKILL` = loaded skill dir.)

**File contract:**
- **Required inputs:** `.work/handoff/spec.md`, `.work/handoff/evidence.md`, `.work/run/passes.jsonl` (init + ≥1 pass).
- **Conditional inputs:** `.work/handoff/verdict.md` (orchestrator-only), `.work/ledger/patterns.md` (orchestrator-only), `GLOSSARY.md`, `docs/adr/`, source files, `.work/scripts/`.
- **Allowed writes:** `.work/handoff/verdict.md`, `.work/ledger/patterns.md` (private Step 4), `.work/run/verify.diff` (temporary), scratch per `definitions.md`.
- **Allowed `work.sh` commands:** `status`, `get`, `diff`, `iteration-id`, `help`; `squash` only after explicit user acceptance in `approve-squash.md`.

## Spine

1. **Preflight, gate on `evidence.md` & build canonical diff.**
   - Run `$SKILL/modes/preflight.md` (`gitignore_mode: require`, `require_iteration: pass`).
   - Require `.work/handoff/spec.md` (else stop → `/new` + `/skill:plan`) and `.work/handoff/evidence.md` (else stop → `/new` + `/skill:execute`).
   - Gate on `evidence.md` Terminal State: `READY_FOR_VERIFY` → proceed | `NO_OP` → stop (nothing to verify) | `PLAN_REQUIRED` → stop (`/new` + `/skill:plan`) | missing/unrecognized → stop (ask user to resume or re-run `/new` + `/skill:execute`). Treat every `evidence.md` claim as an unverified builder assertion.
   - Build `.work/run/verify.diff` via `work.sh diff --patch base..latest` (plus `--stat`/`--name-status` and `git log --oneline "$(work.sh get base)..$(work.sh get latest)"`). If `evidence.md`'s `Pass:` disagrees with `work.sh status`, ignore the evidence line and note it in `verdict.md`.
   - If prior `verdict.md` is `CHANGES_REQUIRED`, load `$SKILL/modes/rework.md`. Extract active prior findings (`Blocking Issues`, `Excuse Comments / Dead Code`, `Escalation Decision`) in memory—**never expose `verdict.md` to reviewers**.

2. **Dispatch two isolated read-only reviewers in parallel.**
   - **Subagent 1:** `spec-breaker` — prompt: `<resolved $SKILL>/agents/spec-breaker.md` (do not read)
   - **Subagent 2:** `arch-proof-auditor` — prompt: `<resolved $SKILL>/agents/arch-proof-auditor.md` (do not read)
   - **Access (both):** read-only; must **not** read `.work/handoff/verdict.md` or `.work/ledger/patterns.md`; no tracked writes; scratch per `definitions.md` (remove before returning); no commits
   - **Pass (both):** resolved paths (`spec.md`, `evidence.md`, `.work/run/verify.diff`, `definitions.md`, optional `GLOSSARY.md`/`docs/adr/`, `.work/scripts/` for auditor), current iteration ID (for scratch per `definitions.md`), plus orchestrator-injected active prior findings + `Escalation Decision` constraints
   - **Returns (both):** 4 separated sections (`Blocking Findings`, `Excuse Comments / Dead Code`, `Advisory Observations`, `Prevention Candidates`) in reply

3. **Independently re-run gate & runtime proof, then write verdict.**
   - On a fresh build, re-run the full gate (`definitions.md`), `evidence.md` §3 Runtime Command, and every Proof Artifact (incl. `.work/scripts/`). Do **not** re-require the historical Before command to fail.
     - Red gate, failing re-run, missing required runtime proof, or unmarked un-rerun artifact → **Blocking Issue**.
     - No single full-gate command → assemble ad hoc and queue a prevention candidate for Step 4.
     - Artifact marked `non-rerunnable: <path>` → record under Could Not Verify with reason (residual uncertainty; not by itself a blocker even if sole runtime proof).
   - Re-check active prior findings and re-check **all** acceptance criteria (even on `CHANGES_REQUIRED`).
   - If review surfaces an unsettled Key Decision needing user input, present conflict, options, and recommendation, wait for decision, and populate `Escalation Decision`.
   - Write `.work/handoff/verdict.md` via `$SKILL/references/verdict-template.md`, pinned to `pass:<N> (<short sha>)` from `work.sh status` / `work.sh get latest`. Set `APPROVED` only when zero Blocking Issues **and** zero Excuse Comments / Dead Code remain; else `CHANGES_REQUIRED`.

4. **Update ledger privately, clean up & route.**
   - Load `$SKILL/modes/ledger-update.md` to merge Prevention Candidates from Step 2 & Step 3 privately.
   - Delete `.work/run/verify.diff` and present `.work/handoff/verdict.md`.
   - `CHANGES_REQUIRED`: suggest `/new` + `/skill:execute` (or `/new` + `/skill:plan` if a blocking finding or `Escalation Decision` shows the spec needs revision). Optionally note ledger candidates recorded for `/skill:harden`. Stop.
   - `APPROVED`: follow `$SKILL/modes/approve-squash.md`.
