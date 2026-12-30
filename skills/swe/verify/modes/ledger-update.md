# Private Pattern Ledger Update

- **When to load:** `verify` Step 4, strictly *after* reviewers finish and `verdict.md` is written.
- **Returns to:** `verify` Step 4 cleanup/routing.

## Rules

- If zero prevention candidates came from Step 2 and Step 3: leave `.work/ledger/patterns.md` untouched (do not create it if absent).
- Otherwise read `.work/ledger/patterns.md` privately (create from `$SKILL/references/patterns-template.md` if absent) and merge candidates:
  - Get current iteration ID via `$SKILL/scripts/work.sh iteration-id`.
  - Count `n` as **distinct iteration IDs**: if the current iteration ID equals an entry's `latest iteration`, leave `n` unchanged; otherwise increment `n` by `1` and update `latest iteration`, `latest` short commit, and evidence.
  - Merge semantically overlapping entries into one, keeping the higher `n` and latest evidence (counting each iteration once).
  - Start new entries at `n: 1`.
  - Preserve unaffected existing entries even when absent from the current diff.
