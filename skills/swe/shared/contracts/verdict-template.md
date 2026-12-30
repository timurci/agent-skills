# Independent Verification Verdict (60-Second Human Review)

<!-- Pure schema for `.work/handoff/verdict.md`. Sole authoritative owner of `Verdict`, findings, and `Escalation Decision`. -->

- **Verdict:** `APPROVED` | `CHANGES_REQUIRED`
- **Reviewed:** `pass:<N> (<short sha>)`
- **Approved Criteria Met:** <acceptance criteria met by this change, even on `CHANGES_REQUIRED`; or `None`.>
- **Escalation Decision:** <when verification escalated a Key Decision: Conflict, Decision, Constraints / Spec Impact, Decided By; otherwise `None`.>
- **Blocking Issues:** <proven/spec-grounded issues with evidence (`file:line` + clause + repro/violation); or `None`.>
- **Advisory (Non-Blocking):** <taste, speculative edge cases, optional follow-ups, out-of-scope hazards; or `None`. Never blocks approval.>
- **Excuse Comments / Dead Code:** <exact `file:line` in added/modified diff lines; or `None`. Blocks `APPROVED`, reported separately from Blocking Issues.>
- **Commands & Evidence Executed:** <exact full-gate and independent runtime-proof commands run by verification, each with a one-line result.>
- **Could Not Verify / Residual Uncertainty:** <unverified requirements, unavailable environments, `non-rerunnable` traces with reasons, and residual risk; or `None`.>
- **Merge Danger & Blast Radius:** <`One-Way Door` or `Two-Way Door`, plus affected areas; if unsure, `One-Way Door` and name the irreversible part.>
