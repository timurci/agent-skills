# Rework Run

- **When to load:** `execute` Step 1 classifies a run as rework (`evidence.md` is `PLAN_REQUIRED` with a matching `**Plan Revision:**` in `spec.md`, or `verdict.md` is `CHANGES_REQUIRED` with no unrevised `PLAN_REQUIRED`).
- **Returns to:** `execute` Step 2.

## Rules

- **Load feedback:**
  - From `CHANGES_REQUIRED` `verdict.md`: `Blocking Issues`, `Excuse Comments / Dead Code`, and any `Escalation Decision` constraints.
  - From `PLAN_REQUIRED` `evidence.md`: `Planning Findings` and `Work So Far`.
  - If `spec.md` has `**Plan Revision:** supersedes verdict pass:<N>`, the revised spec/ADRs supersede that verdict: prior verdict constraints apply only where the revised spec/ADRs do not override them.
  - If `spec.md` has `**Plan Revision:** supersedes PLAN_REQUIRED ...`, the revised spec/ADRs also supersede any earlier `CHANGES_REQUIRED` verdict where they override it: carry forward only non-overridden verdict constraints.
  - Pass the loaded constraints to **both** `test-writer` (if dispatched) and `implementer`.
- **Never exit `NO_OP`:** If a verdict item cannot be reproduced, report it to the user in-session and note it in `evidence.md` §1. If no other work produces a pass, follow `$SKILL/modes/checkpoint-finalize.md` with no staged changes (`Pass:` omitted in `evidence.md`).
- **Excuse comments:** Delete only excuse comments listed under `verdict.md`'s `Excuse Comments / Dead Code`.
- **Before proof when Test Writer is skipped:** Capture the passing baseline check command and result (`Before — Baseline Green`).
