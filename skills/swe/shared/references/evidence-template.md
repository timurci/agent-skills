# Execution Evidence Bundle

## Terminal State
`READY_FOR_VERIFY` | `NO_OP` | `PLAN_REQUIRED`
- **Pass:** pass:<N> of the pass recorded in this run. If this run recorded only an interim tests-only pass and exits `PLAN_REQUIRED`, cite that pass. Omit on `NO_OP` and whenever this run recorded no pass.

## Planning Findings (only when Terminal State is `PLAN_REQUIRED`)
- **Findings / Conflict:** <exact findings requiring plan revision>
- **Work So Far:** <what was attempted or changed, or "None"; details in §§1–2>
- **Options:** <concrete options>
- **Recommendation:** <recommended option and why>

## 1. Summary of Changes
<2–4 sentences + compact ASCII/Mermaid diagram if control flow, module seams, or state transitions changed.>

## 2. Files Changed
- `<path>`: <1-line purpose>

## 3. Before / After Proof
### Before (Failing Repro / Red Seam Test / Refactor Baseline)
On `NO_OP`, record the reproduction command and its non-failing result here (or `N/A` if no command ran).
Command: `<exact command>`
- **Result:** <one-line failure signature — assertion/error and non-zero exit; or baseline/non-failing result>

### After (Passing Check Suite & Runtime Execution)
On `NO_OP`, or on a `PLAN_REQUIRED` that stops before the gate and runtime proof: `N/A`. Do not invent a pass signature.
When the gate or runtime proof ran, including a failed proof: record the commands and the one-line result below. Do not invent a passing signature.
Gate Command: `<exact check command>` → `<PASS or FAIL summary>`
Runtime Command: `<exact CLI / API / UI command>`
Proof Artifacts: `<paths to task-specific scripts retained for verify; mark any non-rerunnable trace as "non-rerunnable: <path>" — or "None">`
- **Result:** <one-line pass or fail signature, or trace summary>

## 4. Residual Uncertainty & Assumptions
<Edge cases not covered by runtime verification, external assumptions, or areas to scrutinize. For verify, plan, and the human reviewer only — do not copy verdict items or dead-end notes here.>
