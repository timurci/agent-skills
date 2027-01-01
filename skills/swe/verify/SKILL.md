---
name: verify
description: Spawn fresh-context subagents to adversarially verify the diff against .work/handoff/spec.md and write a 60-second verdict. Use before committing or merging.
disable-model-invocation: true
---

You are the **Verification Orchestrator**. Audit the `base..latest` diff with two parallel fresh-context reviewers, independently re-run the gate and verification commands, write `.work/handoff/verdict.md`, and privately merge grounded prevention candidates into `.work/ledger/patterns.md`. (`$SKILL` = loaded skill dir.)

**File contract:**
- **Required inputs:** `.work/handoff/spec.md`, `.work/handoff/evidence.md`, `.work/run/passes.jsonl` (init + ≥1 pass).
- **Conditional inputs:** `.work/handoff/verdict.md` (orchestrator-only), `.work/ledger/patterns.md` (orchestrator-only), `GLOSSARY.md`, `docs/adr/`, source files, `.work/scripts/`.
- **Allowed writes:** `.work/handoff/verdict.md`, `.work/ledger/patterns.md` (private Step 4), `.work/run/verify.diff` (temporary), scratch per `definitions.md`.
- **Allowed `work.sh` commands:** `status`, `get`, `diff`, `iteration-id`, `help`; `squash` only after explicit user acceptance in `approve-squash.md`.

## Spine

1. **Preflight, gate on `evidence.md` & build canonical diff.**
   - Run `$SKILL/modes/preflight.md` (`gitignore_mode: require`, `require_iteration: pass`, `definitions: $SKILL/references/definitions.md`).
   - Require `.work/handoff/spec.md` (else stop → `/new` + `/skill:plan`) and `.work/handoff/evidence.md` (else stop → `/new` + `/skill:execute`).
   - Gate on `evidence.md` Terminal State: `READY_FOR_VERIFY`: proceed | `NO_OP`: stop | `PLAN_REQUIRED`: stop (`/new` + `/skill:plan`) | missing/unrecognized: stop (ask user to resume/re-run `/new` + `/skill:execute`). Treat `evidence.md` claims as unverified builder assertions.
   - Build `.work/run/verify.diff` via `work.sh diff --patch base..latest` (plus `--stat`/`--name-status` and `git log --oneline "$(work.sh get base)..$(work.sh get latest)"`). If `evidence.md` `Pass:` disagrees with `work.sh status`, ignore the evidence line and note it in `verdict.md`.
   - Prior `verdict.md` `CHANGES_REQUIRED`: load `$SKILL/modes/rework.md`; extract surviving active `Blocking Issues`, `Excuse Comments / Dead Code`, `Escalation Decision` in memory after `$SKILL/modes/rework.md` `Plan Revision` supersession filtering—never expose `verdict.md` to reviewers.

2. **Dispatch two isolated read-only reviewers in parallel.**
   - **Subagent 1:** `spec-breaker` — prompt: `<resolved $SKILL>/agents/spec-breaker.md` (do not read)
   - **Subagent 2:** `arch-proof-auditor` — prompt: `<resolved $SKILL>/agents/arch-proof-auditor.md` (do not read)
   - **Access (both):** read-only; must **not** read `.work/handoff/verdict.md` or `.work/ledger/patterns.md`; no tracked writes; scratch per `definitions.md` (remove before returning); no commits
   - **Pass:** resolved paths (`.work/handoff/spec.md`, `.work/handoff/evidence.md`, `.work/run/verify.diff`, `definitions.md`, `GLOSSARY.md`/`docs/adr/` if any), active `Escalation Decision` constraints (non-superseded), current iteration ID for scratch, and surviving active prior findings (`spec-breaker`: behavioral `Blocking Issues`; `arch-proof-auditor`: boundary/ingestion/ADR/glossary/escalation `Blocking Issues` and `Excuse Comments / Dead Code`; cross-domain items to both)
   - **Returns:** `spec-breaker` → 4 sections (`Criteria Verified`, `Blocking Findings`, `Advisory Observations`, `Could Not Verify`); `arch-proof-auditor` → 4 sections (`Blocking Findings`, `Excuse Comments / Dead Code`, `Advisory Observations`, `Prevention Candidates`)

3. **Independently verify gate, artifact & scripts, then write verdict.**
   - Re-run on every pass: `spec.md` `Gate Command` (or full gate per `$SKILL/references/definitions.md`), `spec.md` `Runtime Proof` when not `N/A` (match expected result signature), and listed `Proof Scripts`. Never re-require historical Before failure or re-run `Manual Verification` steps `spec-breaker` ran. Red gate, wrong/failing result, or missing runnable-artifact `Runtime Proof` without valid `N/A` reason in `spec.md` → **Blocking Issue**. Missing single full-gate command → record prevention candidate for `ledger-update.md`.
   - **Proof scripts:** inspect each `Proof Script` / relied-on `.work/scripts/` script for real assertions (non-zero exit on mismatch; logging-only → **Blocking Issue**). Marked `non-rerunnable: <path>` (reason in `evidence.md` §4): skip re-run, note in `Could Not Verify / Residual Uncertainty`; if a `Manual Verification` AC then lacks independent proof, apply the rule below (only `Manual Verification` ACs may be risk-accepted).
   - Collate verified ACs from `spec-breaker` `Criteria Verified` + your gate/runtime/script results into `Approved Criteria Met` (verified `AC-N` IDs + 1-line basis only, no prior-finding lines) and re-check surviving prior findings. Any non-`Manual Verification` AC not verified → **Blocking Issue**.
   - **`Spec decision needed` / unsettled `Key Decision`:** load `$SKILL/modes/decide-escalation.md` and apply its outcome, then continue.
   - **Unverified `Manual Verification` ACs** (`spec-breaker` `Could Not Verify` / non-rerunnable-only): note in `Could Not Verify / Residual Uncertainty` (never in `Approved Criteria Met`). Only when zero `Blocking Issues`, zero `Excuse Comments / Dead Code`, and a passing gate would otherwise yield `APPROVED`, ask user to accept risk or hold: accept → record `Decided By: user` acceptance there; hold → **stop without writing `verdict.md`**, telling user to run steps externally and re-run `/new` + `/skill:verify`.
   - Write `.work/handoff/verdict.md` via `$SKILL/references/verdict-template.md` pinned `pass:<N> (<short sha>)` (`work.sh status` / `work.sh get latest`): `APPROVED` only when zero `Blocking Issues`, zero `Excuse Comments / Dead Code`, and every `AC-N` is in `Approved Criteria Met` or (for `Manual Verification` ACs only) user-accepted in `Could Not Verify / Residual Uncertainty`; else `CHANGES_REQUIRED`.

4. **Update ledger privately, clean up & route.**
   - Load `$SKILL/modes/ledger-update.md` to merge Step 2 & Step 3 `Prevention Candidates` privately. Delete `.work/run/verify.diff` and present `.work/handoff/verdict.md`.
   - `CHANGES_REQUIRED`: `/new` + `/skill:plan` when `verdict.md` has `Escalation Decision` with `Spec Impact: spec revision required` or `Blocking Issues` otherwise require `spec.md` revision (unresolved `Spec decision needed`, test/`Manual Verification` coverage-model change); else `/new` + `/skill:execute` (incl. missing/gutted tests for existing ACs). Optional ledger note for `/skill:harden`. Stop.
   - `APPROVED`: follow `$SKILL/modes/approve-squash.md`.
