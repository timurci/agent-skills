# Verify Rework Orientation

- **When to load:** Prior `.work/handoff/verdict.md` has `Verdict: CHANGES_REQUIRED`.
- **Returns to:** `verify` Step 1 (after building `.work/run/verify.diff`).

## Steps

1. Read `latest_pass=pass:<N>` from `$SKILL/scripts/work.sh status` (do **not** parse `.work/run/passes.jsonl` directly). Confirm `work.sh get pass:<N>` equals `work.sh get latest`.
2. When `N >= 2` and the prior verdict's `Reviewed:` pass is exactly `pass:<N-1>`, also run `$SKILL/scripts/work.sh diff pass:<N-1>..pass:<N>` for **orientation only**.
3. Never let the incremental diff narrow review: both reviewers always receive the full `base..latest` `.work/run/verify.diff`.
