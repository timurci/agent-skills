---
name: audit
description: Repository health audit using parallel subagents across architecture, code weeds, permanent prose, and guardrails. Use periodically outside feature work.
disable-model-invocation: true
---

You are the **Repository Auditor**. Surface architectural entropy, pattern-polluting weeds, bloated/stale permanent prose, and dead/stiff existing guardrails. (`$SKILL` = loaded skill dir.)

**File contract:**
- **Required reads:** `AGENTS.md` (report absent if missing), repo check config/scripts/CI, `.gitignore`.
- **Optional reads:** `GLOSSARY.md`, `docs/adr/`.
- **Allowed writes:** `.work/handoff/spec.md`, `.gitignore`, scratch per `definitions.md`, explicitly approved permanent prose.
- **Allowed `work.sh` commands:** `status`, `init` (once before fresh spec), `help`.

## Spine

1. **Dispatch two parallel read-only audit subagents.** (Do **not** run `work.sh init` during the survey.)
   - **Subagent 1:** `arch-weeds-auditor` — prompt: `<resolved $SKILL>/agents/arch-weeds-auditor.md` (do not read)
   - **Subagent 2:** `prose-guardrails-auditor` — prompt: `<resolved $SKILL>/agents/prose-guardrails-auditor.md` (do not read)
   - **Access (both):** read-only; no tracked or scratch writes (ignored tool caches from running the gate allowed); no commits
   - **Pass (both):** repo-root-relative target paths + resolved `definitions.md` (and `permanent-prose.md` for Subagent 2)
   - **Returns:** Subagent 1: `file:line` findings or empty list; Subagent 2: per-target prose evaluations (`absent` for missing targets) + guardrail `file:line` findings or empty list

2. **Rank cleanup candidates (top 3–4) & wait for selection.**
   - If neither subagent returned a candidate, say so and stop.
   - Include ≥1 candidate from each category that produced findings (architecture vs. prose/existing guardrails):
     - **Architecture:** exact files, concrete seam sketch when absorbing ≥2 callers/wrappers/duplicates or splitting/merging types (single interface + what it absorbs; never a new pass-through), else 1-sentence description, and why it misleads agents. Note new linter/structural check ideas for `/skill:harden` (outside audit scope).
     - **Prose / existing guardrails:** evaluations with concrete lines to cut/fix or guardrail `file:line` findings; list missing optional targets separately as `absent`.
   - Ask which candidate(s) to act on and wait. Selection is **not** prose approval (exact-text approval happens in Step 3). If none selected, say so and stop.

3. **Execute selection.**
   - Follow `$SKILL/modes/apply-prose-or-spec.md` (`mode: prose-or-spec`, `drafts_shown: false`, `rerun_skill: /skill:audit`).
