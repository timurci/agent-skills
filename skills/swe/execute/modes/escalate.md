# In-Session Escalation

- **When to load:** Implementation conflicts with spec/ADR; a one-way-door change is needed; Implementer touched a read-only test path; Step 4 gate or runtime proof still fails after 2 repairs; Test Writer remains wrong after re-dispatch or spec is ambiguous; or a spec §6 `PLAN_REQUIRED` trigger fires.
- **Returns to:** Calling step (continue in-session) **or** `$SKILL/modes/plan-required.md`.

## Steps

1. Present the exact conflict, concrete options, and your recommendation. Wait for the user's decision.
2. **If the decision stays within the current spec/ADRs/test contract:**
   - Apply it and continue in the same session with no handoff artifact.
   - If the trigger was a touched read-only test path, restore/discard the touched test path(s) and re-run the affected slice and proof—never accept modified test paths as the baseline.
3. **If it requires changing the spec, ADR, public contract, test contract, or a one-way-door commitment:**
   - Route directly to `$SKILL/modes/plan-required.md` (do **not** run gate/runtime proof on a test-tamper violation).
