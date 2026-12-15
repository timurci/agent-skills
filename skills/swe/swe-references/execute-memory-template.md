# Execution Memory

Keep this file compact (~30 lines max, one line per fact), pruning resolved blockers and superseded notes into the pass log. No commit or tree IDs here — they live under `.work/run/`. The current pass outcome lives in `.work/handoff/evidence.md` Terminal State; never duplicate the current evidence/verdict payload — point to handoff instead; the Pass Log keeps one-line historical summaries.

- **Task:** `<1-line title matching .work/handoff/spec.md or the direct task prompt>`
- **Pass:** `<n>`
- **Bug Reproduced:** `N/A` | `yes — <test or script path>` | `no (NO_OP)`

## Contract Tests
- `<test path>` — `<slices / behaviors covered>`

## Open Work & Blockers
- `<remaining execution slice, or pointer only — verdict Blocking #n / evidence Escalation awaiting decision. Never restate verdict items or escalation text here.>`

## Key Facts & Dead Ends
- `<non-obvious runtime constraint or failed premise not to repeat — facts for the Test Writer/Implementer subagents only; do not copy into evidence §4>`

## Pass Log
- `Pass <n>: <historical outcome> — <one-line summary>`
