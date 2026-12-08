# Execution Evidence Bundle

## Terminal State
`READY_FOR_VERIFY` | `NO_OP` | `ESCALATE`

## 1. Summary of Changes
<2–4 sentences + a compact ASCII or Mermaid diagram/statechart if control flow, module seams, or state transitions changed.>

## 2. Files Changed
- `<path>`: <1-line purpose>

## 3. Before / After Proof (The Receipts)
### Before (Failing Repro / Red Seam Test / Refactor Baseline)
Command: `<exact command>`
Output:
```text
<exact captured snippet>
```

### After (Passing Check Suite & Runtime Execution)
Gate Command: `<exact check command>` → `<PASS summary>`
Runtime Command: `<exact CLI / API / UI command>`
Proof Artifacts: `<paths to task-specific scripts/harnesses retained for verify, or "None">`
Output:
```text
<exact captured passing output or trace>
```

## 4. Residual Uncertainty & Assumptions
<Honest list of edge cases not covered by runtime verification, external service assumptions, or areas the reviewer should scrutinize.>

## 5. Independent Verification Verdict (60-Second Human Review)
- **Verdict:** `APPROVED` or `CHANGES_REQUIRED`.
- **Blocking Issues:** <Proven public-behavior breaks, failing full-gate checks, spec mismatches, reward-hacked tests, broken module boundaries, or "None".>
- **Excuse Comments / Dead Code to Strip:** <Exact `file:line` locations, or "None".>
- **Rework History:** <Brief one-line summary per pass if auto-rework ran.>
- **Merge Danger & Blast Radius:** <Two-Way Door or One-Way Door, plus what else could be affected.>
- **Next Action:** <Approval, remaining blocker for human decision, or optional hardening.>
