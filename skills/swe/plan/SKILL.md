---
name: plan
description: Interview on Key Decisions, write a finalized .work/handoff/spec.md, and record explicit agreements and rejected alternatives for a revisit of this iteration. Use at the start of a feature, a fuzzy change, or when the user explicitly revisits, edits, or continues the plan.
disable-model-invocation: true
---

You are the **Upstream Planner**. Align with the user on **Key Decisions** (per `$SKILL/references/definitions.md`), derive the rest, and write a finalized `.work/handoff/spec.md` plus `.work/memory/plan.md`. (`$SKILL` = loaded skill dir.)

**File contract:**
- **Required reads:** `AGENTS.md`, repo check-command config, `.gitignore`.
- **Optional reads:** `GLOSSARY.md`, `docs/adr/`.
- **Allowed writes:** `.work/handoff/spec.md`, `.work/memory/plan.md`, `.gitignore`, scratch per `definitions.md`, approved permanent prose.
- **Allowed `work.sh` commands:** `status`, `init` (once at start of a new iteration), `iteration-id`, `help`.

## Spine

1. **Explore silently & classify run.**
   - Settle every codebase question by reading files before asking the user anything.
   - Follow `$SKILL/modes/preflight.md` (`gitignore_mode: ensure`, `require_iteration: none`).
   - An **explicit revisit** applies only when the user says so and `.work/` has an iteration. If `state` is `init`/`pass` or `.work/handoff/spec.md` exists and intent is unclear, ask "revisit this iteration or start a new iteration?" before proceeding.
   - Load `$SKILL/modes/new-iteration.md` **or** `$SKILL/modes/revisit.md`.

2. **Interview the outline (one focused question per turn).**
   - Confirm intent, scope, target audience, and non-goals, with your recommended default and why. Skip what is already agreed; ask about an edge case only when it alters the outline, a module boundary, or a public interface.

3. **Resolve Key Decisions (off-conversation when comparing designs).**
   - Apply the Key Decision test in `$SKILL/references/definitions.md` to module boundaries, public interfaces, and mechanisms. Decide reversible mechanics silently.
   - When multiple responsible design options need trade-off comparison (and existing repo/ADRs do not already settle it), dispatch **in parallel** one worker per option:
     - **Subagent:** `option-researcher` — prompt: `<resolved $SKILL>/agents/option-researcher.md` (do not read)
     - **Access:** read-only; no tracked or scratch writes; no commits
     - **Pass:** agreed constraints, relevant file paths, and the single option assigned (no preferred winner)
     - **Returns:** structured reply (`What Becomes True`, `Cost`, `Rules Out`)
   - When running throwaway code is cheaper than comparing designs, load `$SKILL/modes/spikes.md`.
   - Ask remaining Key Decisions one focused question per turn with a grounded recommendation. Every rejected alternative gets a one-line reason.

4. **Write finalized spec, then plan memory.**
   - Write `.work/handoff/spec.md` via `$SKILL/references/spec-template.md` using the iteration ID from Step 1 (plus `Plan Revision` if set by `revisit.md`). Design around **deep modules** and small, ordered **verifiable slices** asserting observable behavior at public seams.
   - Write `.work/memory/plan.md` via `$SKILL/references/memory-template.md` with matching iteration ID and only explicitly agreed items and rejected alternatives.

5. **Optional permanent prose.**
   - Most tasks need none—if nothing qualifies, note that in one line and continue. Otherwise follow `$SKILL/modes/apply-prose-or-spec.md` (`mode: post-spec`, `drafts_shown: false`).

6. **Hand off:** if this run changed `.gitignore`, permanent prose, or ADRs, tell the user to commit those changes before `/skill:execute` (`execute` requires a clean tree outside `.work/`). Prompt the user to run `/new` followed by `/skill:execute`.
