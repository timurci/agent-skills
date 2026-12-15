# Execution Memory

Keep this file compact (~30 lines max): one line per fact, pruning resolved blockers and superseded notes into the pass log. Do not copy commit or tree IDs here (`.work/run/base` and `.work/run/pre-impl.tree` live under `.work/run/`).

- **Task:** `<1-line title matching .work/handoff/spec.md or the direct task prompt>`
- **Pass:** `<n>`
- **Last Outcome:** `IN_PROGRESS` | `READY_FOR_VERIFY` | `ESCALATE` | `NO_OP`
- **Bug Reproduced:** `N/A` | `yes — <test or script path>` | `no (NO_OP)`

## Contract Tests
- `<test path>` — `<slices / behaviors covered>`

## Completed Slices
- `<slice>` — `<public interface / module touched>`

## Open Work & Blockers
- `<remaining slice, active verdict item, or escalation conflict>`

## Key Facts & Dead Ends
- `<non-obvious runtime constraint or failed premise not to repeat>`

## Pass Log
- `Pass <n>: <outcome> — <one-line summary>`
