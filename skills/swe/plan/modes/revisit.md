# Explicit Revisit / Continuation

- **When to load:** The user explicitly revisits, edits, or continues an existing iteration in `plan` Step 1.
- **Returns to:** `plan` Step 2 (keeping the existing iteration ID).

## Steps

1. Run `$SKILL/scripts/work.sh iteration-id`. If it fails, **stop**, report there is no iteration to continue, offer a new iteration, and run `init` only after the user agrees. Do **not** run `init` on a valid revisit.
2. Read `.work/memory/plan.md` and `.work/handoff/spec.md` (missing files count as empty).
   - If `.work/handoff/evidence.md` has Terminal State `PLAN_REQUIRED`, also read its `Planning Findings`, `Work So Far`, and `Pass:` label.
   - If returning from `verify` for spec/design revision, also read `.work/handoff/verdict.md` findings, any `Escalation Decision`, and its `Reviewed:` label.
3. Classify whether in-place rewriting is sanctioned:
   - **Sanctioned continuation** (`evidence.md` is `PLAN_REQUIRED`, or returning from `verify` with an active `verdict.md` for spec/design revision): leave `evidence.md`, `verdict.md`, `.work/scripts/`, recorded passes, and branch commits intact. Plan to set `**Plan Revision:**` in `spec.md` to:
     - `supersedes PLAN_REQUIRED pass:<N>` (or `supersedes PLAN_REQUIRED no pass` if `Pass:` omitted), or
     - `supersedes verdict pass:<N>` using the verdict's `Reviewed:` pass label.
   - **Unsanctioned with execution state** (`evidence.md`, `verdict.md`, `.work/scripts/`, or `state` in `{pass, squashed}`): **stop** and warn that rewriting the spec in place leaves that state stale; recommend starting a new iteration unless the user explicitly asks to discard that state.
   - **No execution state yet:** rewrite in place safely.
4. Carry forward agreements that still apply; leave rejected alternatives closed unless the user reopens them. In Step 4, keep the existing iteration ID and include carried-forward agreements/rejections in `.work/memory/plan.md`.
