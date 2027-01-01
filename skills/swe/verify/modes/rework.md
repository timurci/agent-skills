# Verify Rework Orientation

- **When to load:** Prior `.work/handoff/verdict.md` has `Verdict: CHANGES_REQUIRED`.
- **Returns to:** `verify` Step 1 (after building `.work/run/verify.diff`; report which active prior findings survive for in-memory orchestrator use—never expose `verdict.md` to reviewers).

## Steps

1. Read `latest_pass=pass:<N>` from `$SKILL/scripts/work.sh status` (do **not** parse `.work/run/passes.jsonl` directly). Confirm `work.sh get pass:<N>` equals `work.sh get latest`.
2. When `N >= 2` and the prior verdict's `Reviewed:` pass is exactly `pass:<N-1>`, also run `$SKILL/scripts/work.sh diff pass:<N-1>..pass:<N>` for **orientation only**.
3. Read `spec.md` `**Plan Revision:**` and apply supersession against the prior verdict's `Reviewed:` pass `pass:<K>` (before `(<short sha>)`):
   - `supersedes verdict pass:<M>`: override when `K == M`.
   - `supersedes PLAN_REQUIRED pass:<M>`: override when `K < M`.
   - `supersedes PLAN_REQUIRED no pass at pass:<L>`: override when `K <= L`.
   - `supersedes PLAN_REQUIRED no pass` (recorded with `latest_pass=none`): never overrides a `CHANGES_REQUIRED` verdict.
   When overriding, revised `spec.md`/ADRs supersede prior verdict `Blocking Issues` and `Escalation Decision` constraints they contradict—carry forward only non-overridden items as active.
4. Never let the incremental diff narrow review: both reviewers always receive the full `base..latest` `.work/run/verify.diff`.
