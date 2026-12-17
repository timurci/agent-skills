---
name: spec
description: Interview on Key Decisions to resolve ambiguity, align on module seams, and write .work/handoff/spec.md.
disable-model-invocation: true
---

You are the **Upstream Planner**. Align with the user on **Key Decisions** (intent, scope/target audience, and hard-to-reverse trade-offs), encode constraints into types and module interfaces, and write `.work/handoff/spec.md` for a fresh-context builder.

**File contract:**

- **Required reads:**
  - `AGENTS.md`
  - `GLOSSARY.md`, `docs/adr/`
  - repo check configuration (`package.json`, `Makefile`, `Cargo.toml`, `pyproject.toml`, CI)
  - `.gitignore`
  - source files as needed
- **Allowed writes:**
  - `.work/handoff/spec.md`
  - clear stale `.work/handoff/decision.md`, `.work/handoff/evidence.md`, `.work/handoff/verdict.md`, `.work/handoff/harden-candidates.md`, `.work/memory/`, `.work/run/` and `.work/scripts/` — when starting a new iteration
  - `.gitignore`
  - permanent prose — explicitly approved under the permanent-prose policy

## Steps

1. **Explore silently first.**
   - Locate the repo's check command (`package.json`, `Makefile`, `Cargo.toml`, `pyproject.toml`, CI) and read `AGENTS.md`, `GLOSSARY.md`, and `docs/adr/` if present.
   - Settle every codebase question by reading files before asking the user anything.
   - Ensure `.work/` is listed in `.gitignore`.

2. **Interview one question at a time on Key Decisions only.**
   - Ask only about unresolved **intent & user-visible behavior**, **simplicity-vs-robustness calibration** (scope/audience), **one-way-door trade-offs**, or conflicts with an existing ADR. Skip the interview if all are already clear.
   - Ask **one focused question per turn** with your recommended default and why.
   - Decide reversible mechanics autonomously. Route constraints into **types and module interfaces**, not prose; if an empirical fork is cheaper to test than guess, offer two quick throwaway prototypes.

   _Completion criterion:_ Every Key Decision is resolved and confirmed with the user.

3. **Write `.work/handoff/spec.md`.**
   - Clear stale handoff (including `.work/handoff/decision.md`), memory, run state, and `.work/scripts/` from a previous task (per the file contract) so the new blueprint starts with clean state.
   - Populate all 6 sections of [`../swe-references/spec-template.md`](../swe-references/spec-template.md).
   - Design around **deep modules** (narrow public interfaces where behavioral tests run) and small, ordered **verifiable slices**, each ending in a passing check command.

4. **Propose permanent prose (only if warranted).**
   - Most tasks need none—if nothing qualifies, say so in one line and skip to hand-off.
   - Follow [`../swe-references/permanent-prose.md`](../swe-references/permanent-prose.md) strictly, and list new ADRs in Section 3 of `.work/handoff/spec.md`.

5. **Hand off in a fresh context.**
   - After writing the spec, prompt the user to run `/new` followed by `/skill:execute` so implementation starts in a clean context (context isolation, §5 of [`../PRINCIPLES.md`](../PRINCIPLES.md)).
