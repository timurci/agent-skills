# Independent Verification Verdict (60-Second Human Review)

<!-- Pure schema for `.work/handoff/verdict.md`. Sole authoritative owner of `Verdict`, findings, and `Escalation Decision`. -->

- **Verdict:** `APPROVED` | `CHANGES_REQUIRED`
- **Reviewed:** `pass:<N> (<short sha>)`
- **Approved Criteria Met:** <AC IDs met and independently verified at the reviewed pass (with 1-line proof basis each), even on `CHANGES_REQUIRED`; or `None`.>
- **Escalation Decision:** <when verification escalated a Key Decision or Spec decision needed to the user: Conflict, Decision, Constraints / Spec Impact, Decided By; otherwise None.>
- **Blocking Issues:** <proven/spec-grounded issues with evidence (`AC-N` or `file:line` + governing clause + repro/violation); or `None`.>
- **Advisory (Non-Blocking):** <taste, speculative edge cases, optional follow-ups, out-of-scope hazards; or `None`. Never blocks approval.>
- **Excuse Comments / Dead Code:** <exact file:line (excuse comments on added/modified diff lines only; dead code per `definitions.md`); or `None`. Blocks `APPROVED`, reported separately from `Blocking Issues`.>
- **Commands & Evidence Executed:** <exact full-gate, test, and reproduction commands run by verification, each with a one-line result.>
- **Could Not Verify / Residual Uncertainty:** <unverified `Manual Verification` ACs or non-rerunnable proofs with reasons, unavailable environments, and residual risk — including explicit user risk acceptance (`Decided By: user`) for any unverified `Manual Verification` AC accepted on `APPROVED`; or `None`.>
- **Merge Danger & Blast Radius:** <`One-Way Door` or `Two-Way Door`, plus affected areas; if unsure, `One-Way Door` and name the irreversible part.>
