# Decision Escalation (`Spec decision needed` / Unsettled Key Decision)

- **When to load:** `verify` Step 3 finds `Spec decision needed` items in `spec-breaker` `Blocking Findings` or another unsettled `Key Decision` (`$SKILL/references/definitions.md`).
- **Returns to:** `verify` Step 3 verdict writing.

## Steps

1. Present the conflict, concrete options, and recommendation per item (group related items); wait for the user's decision. Record `Escalation Decision` for `verdict.md` (`Conflict, Decision, Constraints / Spec Impact, Decided By`).
2. Classify each decision by `Spec Impact`:
   - **Spec revision required** (changes an AC `Then` / test obligation, adds/removes an AC, changes `Manual Verification`/`Guard Command`, `Scope`, `Non-Goals`, `Public Interfaces`, or ADR): set `Spec Impact: spec revision required`, keep the unresolved item in `Blocking Issues` (spec/test contract does not yet reflect it), and set `Verdict: CHANGES_REQUIRED`.
   - **No spec change needed** (user confirms behavior is outside contract/`Non-Goals` or not required by `spec.md`): record rationale with `Spec Impact: none` and remove that `Spec decision needed` item from `Blocking Issues`.
