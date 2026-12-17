# Verification Memory

Task-ID: <YYYYMMDD-slug>

Keep this file compact (~30 lines max, one line per cleared item), pruning resolved findings to one-line pass-log summaries. No commit or tree IDs here — `.work/run/base` lives under `.work/run/`. Current verdict status and open findings live in `.work/handoff/verdict.md`, harden ledger entries in `.work/ledger/harden-candidates.md`; never duplicate those current payloads — point to handoff instead; the Pass Log keeps one-line historical verdict summaries.

- **Task:** `<short 1-line title for this Task-ID>`
- **Passes:** `<n>`

## Cleared
- `<slice/interface/edge case>` — `<command or file:line>`

## Pass Log
- `Pass <n>: <historical verdict> — <one-line summary>`
