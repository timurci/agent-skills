# Explicit Revisit / Continuation

- **When to load:** The user explicitly revisits, edits, or continues an existing iteration in `plan` Step 1.
- **Returns to:** `plan` Step 2 (keeping the existing iteration ID).

## Steps

1. Run `$SKILL/scripts/work.sh iteration-id`. If it fails, **stop**, report there is no iteration to continue, offer a new iteration, and run `init` only after the user agrees. Do **not** run `init` on a valid revisit.
2. Read `.work/memory/plan.md` and `.work/handoff/spec.md` (missing files count as empty).
   - If `.work/handoff/evidence.md` has Terminal State `PLAN_REQUIRED`, also read its `Planning Findings`, `Work So Far`, and `Pass:` label; if `Pass:` is omitted, read `latest_pass` from `$SKILL/scripts/work.sh status`.
   - If returning from `verify` for spec/design revision, also read `.work/handoff/verdict.md` findings, any `Escalation Decision`, and its `Reviewed:` label.
3. Classify whether in-place rewriting is sanctioned:
   - **Sanctioned continuation** (`evidence.md` is `PLAN_REQUIRED`, or returning from `verify` with an active `verdict.md` for spec/design revision): leave `evidence.md`, `verdict.md`, `.work/scripts/`, recorded passes, and branch commits intact. Plan to set `**Plan Revision:**` in `spec.md` to:
     - `supersedes PLAN_REQUIRED pass:<N>` if `Pass:` is present; `supersedes PLAN_REQUIRED no pass` if `Pass:` is omitted and `latest_pass=none`; or `supersedes PLAN_REQUIRED no pass at pass:<L>` if `Pass:` is omitted and `latest_pass=pass:<L>`, or
     - `supersedes verdict pass:<N>` using `pass:<N>` from the verdict's `Reviewed:` label (without `(<short sha>)`).
   - **Unsanctioned with execution state** (`evidence.md`, `verdict.md`, `.work/scripts/`, or `state` in `{pass, squashed}`): **stop** and warn that rewriting the spec in place leaves that state stale; recommend starting a new iteration unless the user explicitly asks to discard that state.
   - **No execution state yet:** rewrite in place safely.
4. Carry forward agreements that still apply; leave rejected alternatives closed unless the user reopens them. In Step 4, keep the existing iteration ID and include carried-forward agreements/rejections in `.work/memory/plan.md`. On revisit, compute `**AC Changes:**` fresh from the old `spec.md` read in Step 2 versus the new `spec.md` (never copy a prior `AC Changes` value): `changed` = `AC-N` IDs added or with `Given/When/Then`/`Manual Verification`/`Guard Command` changes, `removed` = removed `AC-N` IDs, `test_obsolete` = `AC-N` IDs newly carrying `Manual Verification` or `Guard Command` (previously lacking both), `interfaces_changed=yes` if `Public Interfaces` changed, `ingestion_changed=yes` if `Ingestion Boundary` changed. Write only non-default keys per `spec-template.md` (comma-separated IDs, no spaces inside values), or `none` if all are at default.
