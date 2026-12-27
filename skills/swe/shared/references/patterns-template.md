# Pattern Ledger

Transient cross-iteration evidence for `/skill:harden` — not permanent repository truth. `verify` appends or updates entries, describing each pattern at the invariant level so it survives code changes; `harden` consumes and removes resolved/rejected entries. The ledger persists across iterations and new specs.

## Candidates
- **<change-resilient pattern / invariant>** — observed in `<n>` distinct iterations — latest iteration: `<iteration-id>` — latest: `<short commit>` — `<file:line or command output>`

## Counting and merging

- Get the current iteration id with `work.sh iteration-id`.
- An entry's `n` counts distinct iteration IDs. If the current iteration id equals the entry's `latest iteration`, leave `n` unchanged; otherwise increment `n` by 1 and update `latest iteration`, `latest` commit, and evidence.
- Merge semantically overlapping entries into one, keeping the higher count and latest evidence (each iteration counted once).
- A new entry starts at `n: 1`.
