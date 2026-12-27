# Verify Rework

On a **rework** (prior `verdict.md` has `CHANGES_REQUIRED`), read N from the latest `"type":"pass"` object's `n` in `.work/run/passes.jsonl`, confirm `work.sh get pass:<N>` equals `work.sh get latest`, and when `N >= 2` and the prior verdict's `Reviewed:` pass is exactly `pass:<N-1>`, also run `work.sh diff pass:<N-1>..pass:<N>` for orientation only — never let it narrow review; reviewers always read the full `base..latest` `.work/run/verify.diff`.
