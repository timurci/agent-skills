# `NO_OP` Exit

- **When to load:** Fresh-run `execute` Step 2 hits `spec.md` `NO_OP Trigger` or a bug reproduction does not fail.
- **Returns to:** `Stop`.

## Steps

1. Confirm no tracked changes exist (`git status --porcelain --untracked-files=normal` clean).
2. Write `.work/handoff/evidence.md` via `$SKILL/references/evidence-template.md` with Terminal State `NO_OP`, `Pass:` omitted, Before command/result, and After `N/A`.
3. Make **no** commit, `work.sh record`, or `work.sh undo`. Do **not** dispatch `test-writer` or prompt `/skill:verify`.
4. Report the `NO_OP` outcome to the user and stop.
