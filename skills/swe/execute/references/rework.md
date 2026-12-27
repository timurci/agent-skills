# Rework Run

Use when `execute` classifies the run as a rework run in Step 1.

- **Feedback:** load active verdict feedback (`Blocking Issues`, `Excuse Comments / Dead Code`, and any `Escalation Decision` constraints) when the verdict is `CHANGES_REQUIRED`, or the evidence's Planning Findings and Work So Far for a plan-revised continuation. If the spec's `**Plan Revision:**` is `supersedes verdict pass:<N>`, the revised spec/ADRs supersede that verdict: prior verdict constraints apply only where the revised spec/ADRs do not override them. Carry the loaded constraints into both subagents.
- **Terminal `NO_OP`:** never exit `NO_OP` on a rework run. A verdict item that cannot be reproduced is reported to the user in-session and recorded under §1 Summary of Changes in the evidence. If no other work produces a pass, follow Step 4's no-change `READY_FOR_VERIFY` exit with `Pass:` omitted.
- **Excuse comments:** delete only excuse comments listed under the verdict's `Excuse Comments / Dead Code` section (per `$SKILL/references/conventions.md`).
- **Before proof when the Test Writer is skipped:** capture the passing baseline check command and result (`Before — Baseline Green`).
