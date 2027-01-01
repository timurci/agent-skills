# In-Session Escalation

- **When to load:** `execute` Step 2 test-writer validation failure / untestable or ambiguous AC `Then` / failing baseline or repro, Step 3 implementer blocker or read-only test violation, Step 4 gate or verification proof failing after 2 repairs, or `spec.md` `PLAN_REQUIRED Trigger` firing.
- **Returns to:** Calling step (continue in-session) **or** `$SKILL/modes/plan-required.md`.

## Steps

1. Present the exact conflict, concrete options, and your recommendation. Wait for the user's decision.
2. **If the decision stays strictly within current `spec.md` (without changing AC wording or fields), ADRs, and test contract:**
   - Apply it in-session and continue with no handoff artifact (`spec.md` stays read-only).
   - If the trigger was a touched read-only test path, restore/discard the touched test path(s) and re-run the affected tests and verification commands—never accept modified test paths as the baseline.
3. **If it requires changing `spec.md` (incl. settling an ambiguous AC `Then` or switching an AC between automated test and `Manual Verification` coverage), ADRs, public interface, or a one-way-door commitment:**
   - Route directly to `$SKILL/modes/plan-required.md` (do **not** run gate/verification proof on a test-tamper violation).
