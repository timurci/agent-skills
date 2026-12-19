# Execution Evidence Bundle

## Terminal State
`READY_FOR_VERIFY` | `NO_OP` | `ESCALATE`
- **Pass:** pass:<N> (final recorded pass; on ESCALATE-from-tamper cite the interim tests-only pass:<N>; omit on `NO_OP`)

## Escalation (only when Terminal State is `ESCALATE`)
- **Conflict:** <exact conflict requiring a human decision>
- **Options:** <concrete options>
- **Recommendation:** <recommended option and why>

## 1. Summary of Changes
<2–4 sentences + compact ASCII/Mermaid diagram if control flow, module seams, or state transitions changed.>

## 2. Files Changed
- `<path>`: <1-line purpose>

## 3. Before / After Proof
### Before (Failing Repro / Red Seam Test / Refactor Baseline)
Command: `<exact command>`
- **Result:** <one-line failure signature — assertion/error and non-zero exit; or baseline result for refactors>

### After (Passing Check Suite & Runtime Execution)
Gate Command: `<exact check command>` → `<PASS summary>`
Runtime Command: `<exact CLI / API / UI command>`
Proof Artifacts: `<paths to task-specific scripts retained for verify — including any unique non-rerunnable trace — or "None">`
- **Result:** <one-line pass signature or trace summary>

## 4. Residual Uncertainty & Assumptions
<Edge cases not covered by runtime verification, external assumptions, or areas to scrutinize. For verify and the human reviewer only — do not copy verdict items, escalation text, or dead-end notes here.>
