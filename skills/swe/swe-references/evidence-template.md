# Execution Evidence Bundle

## Terminal State
`READY_FOR_VERIFY` | `NO_OP` | `ESCALATE`
Run State: `.work/run/` (`base`, `pre-impl.tree`, `execute-memory.md`, `verify-memory.md`)

## 1. Summary of Changes
<2–4 sentences + compact ASCII/Mermaid diagram if control flow, module seams, or state transitions changed.>

## 2. Files Changed
- `<path>`: <1-line purpose>

## 3. Before / After Proof
### Before (Failing Repro / Red Seam Test / Refactor Baseline)
Command: `<exact command>`
```text
<exact captured snippet>
```

### After (Passing Check Suite & Runtime Execution)
Gate Command: `<exact check command>` → `<PASS summary>`
Runtime Command: `<exact CLI / API / UI command>`
Proof Artifacts: `<paths to task-specific scripts retained for verify, or "None">`
```text
<exact captured passing output or trace>
```

## 4. Residual Uncertainty & Assumptions
<Edge cases not covered by runtime verification, external assumptions, or areas to scrutinize.>

## 5. Independent Verification Verdict (60-Second Human Review)
- **Verdict:** `APPROVED` | `CHANGES_REQUIRED`
- **Blocking Issues:** <Proven public-behavior breaks, failing full gate, spec mismatches, reward-hacked tests, broken module boundaries, or "None".>
- **Excuse Comments / Dead Code:** <Exact `file:line` locations, or "None".>
- **Merge Danger & Blast Radius:** <Two-Way Door or One-Way Door, plus affected areas.>
- **Harden Candidates:** <Recurring mistake patterns or missing gates for `/skill:harden`, or "None".>
- **Next Action:** <Ready to commit, run `/skill:execute` for blocking issues, remaining blocker for human decision, or optional `/skill:harden`.>
