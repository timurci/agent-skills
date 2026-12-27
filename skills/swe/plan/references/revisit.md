# Explicit Revisit

Use this mode only when the user explicitly revisits, edits, or continues an existing iteration.

- Before rewriting, read `.work/memory/plan.md` and the current `.work/handoff/spec.md` (missing files count as empty). When `.work/handoff/evidence.md` has Terminal State `PLAN_REQUIRED`, also read its Planning Findings and Work So Far sections; when returning from `verify` for spec/design revision, also read the active `.work/handoff/verdict.md` findings and any `Escalation Decision`.
- Do not run `work.sh init`. Run `work.sh iteration-id`; if it fails, stop and say there is no iteration to continue, offer a new iteration, and run `init` only after the user agrees.
- If `.work/handoff/evidence.md` has Terminal State `PLAN_REQUIRED`, or the user is continuing from `verify` with an active `verdict.md` for spec/design revision, this is a sanctioned continuation of the same iteration: update the spec and plan memory in place, then retire the consumed `.work/handoff/evidence.md` and any stale active `.work/handoff/verdict.md` before handing off, so the next `execute` starts from the revised spec. Leave `.work/scripts/`, recorded passes, and branch commits intact.
- Otherwise, if the iteration already has execution state (`evidence.md`, `verdict.md`, `.work/scripts/`, or recorded passes), stop and warn that rewriting the spec in place would leave that state stale; start a new iteration instead unless the user explicitly asks to discard that state.
- Carry forward agreements that still apply and leave a rejected alternative closed unless the user reopens it.
- In Step 4, keep the existing iteration id and rewrite `.work/handoff/spec.md` in place; `.work/memory/plan.md` also records carried-forward agreements and rejections.
