# Apply Permanent Prose and/or Write Fresh Spec

- **When to load:** After a skill produces permanent-prose proposals and/or approved executable/check work to hand off via `.work/handoff/spec.md`.
- **Parameters:**
  - `mode`: `prose-or-spec` (`audit`, `harden`) | `post-spec` (`plan` Step 5 — `spec.md` already exists and `init` already ran).
  - `drafts_shown`: `true` (exact prose drafts already approved in the prior step) | `false` (selection happened, exact-text per-item approval still required).
  - `rerun_skill`: `/skill:audit` | `/skill:harden` (used when prose + executable work are both selected; omit for `post-spec`).
- **Returns to:** `Stop` (or caller's Step 6 handoff line for `post-spec`).

## 1. Permanent Prose Branch (when any prose item is selected/proposed)

Follow `$SKILL/references/permanent-prose.md`:

- If `drafts_shown: false`: show the exact full draft (or exact lines to prune/delete) and wait for explicit per-item approval before editing.
- Apply **only** explicitly approved items and report the updated paths.
- If `mode: post-spec`:
  - List any newly created/updated ADR paths under `Relevant ADRs` in `.work/handoff/spec.md`.
  - Return to caller for handoff.
- If `mode: prose-or-spec`:
  - If **at least one** prose item was applied: tell the user to commit the updated prose before running `/skill:execute`; if executable/check work was **also** selected/approved, **stop here** and instruct the user to commit first, then re-run `<rerun_skill>` for the executable work.
  - If **no** prose items were applied: if executable/check work was selected/approved, continue to §2; otherwise report no changes applied and stop.

## 2. Fresh Spec Branch (`mode: prose-or-spec`, no prose applied this turn)

Do **not** edit tracked files (check scripts, CI, or source code) here.

1. Run `$SKILL/modes/preflight.md` with `gitignore_mode: ensure`, `require_iteration: none`, `definitions: $SKILL/references/definitions.md`.
2. Follow **Starting a New Iteration (`work.sh init`)** in `$SKILL/modes/preflight.md` once (confirm if an open iteration exists; never run `init` per item).
3. Write **one** `.work/handoff/spec.md` following `$SKILL/references/spec-template.md` using the iteration ID printed by `work.sh init`.
4. If this run changed `.gitignore`, tell the user to commit it before `/skill:execute` (`execute` requires a clean tree outside `.work/`). Prompt the user to run `/new` followed by `/skill:execute`, and stop.
