# Execution Evidence Bundle

<!-- Pure schema for `.work/handoff/evidence.md`. Sole authoritative owner of `Terminal State`. -->

## Terminal State

`READY_FOR_VERIFY` | `NO_OP` | `PLAN_REQUIRED`

- **Pass:** `pass:<N>` recorded in this run (including a finalized `PLAN_REQUIRED` pass). Omit on `NO_OP` and whenever this run recorded no pass.

## Planning Findings (only when Terminal State is `PLAN_REQUIRED`)

- **Findings / Conflict:** <exact findings requiring plan revision>
- **Work So Far:** <what was attempted or changed, or `None`; details in §§1–2>
- **Options:** <concrete options>
- **Recommendation:** <recommended option and why>

## 1. Summary of Changes

<2–4 sentences + compact ASCII/Mermaid diagram if control flow, public interfaces, or state transitions changed.>

## 2. Files Changed

- `<path>`: <1-line purpose>

## 3. Before / After Proof

### Before (Failing Repro / Red Regression Test / Refactor Baseline)

Command: `<exact command(s) run — separate multiple with ; when several Before checks apply, or N/A on NO_OP if no command ran>`
- **Result:** <one-line result per command above, separated by `;` in the same order (failure signature / non-zero exit or baseline/non-failing result)>

### After (Passing Gate & Verification)

_Use `N/A` on `NO_OP` or on a `PLAN_REQUIRED` that stops before gate/verification. Do not invent a pass signature._

Gate Command: `<exact check command>` → `<PASS or FAIL summary>`
Runtime Proof: `<exact command(s) run for spec.md Runtime Proof (or self-asserting runner under .work/scripts/) and one-line result, or N/A with the spec's stated reason>`
Manual & Repro Verification: `<commands run for Manual Verification ACs (or steps attempted but unrunnable here + reason) and edge-case/rework reproductions, each with a one-line result/reason; or N/A when none apply>`
Proof Scripts: `<paths to retained self-asserting scripts under .work/scripts/ (including guard-rejection scripts), or None; mark a genuinely non-rerunnable trace only as "non-rerunnable: <path>" with its reason in §4>`

## 4. Residual Uncertainty & Assumptions

<Edge cases not covered by automated tests or executed verification, external assumptions, or areas to scrutinize. Do not copy verdict items or dead-end notes here.>
