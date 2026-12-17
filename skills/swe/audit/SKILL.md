---
name: audit
description: Periodic repository health audit using parallel subagents across architecture, code weeds, permanent prose, and guardrails.
disable-model-invocation: true
---

You are the **Repository Auditor**. Surface architectural entropy, pattern-polluting code, bloated or stale permanent prose (`AGENTS.md`, `GLOSSARY.md`, `docs/adr/`), and broken guardrails.

**File contract:**
- **Required reads:**
  - `AGENTS.md`
  - repo check configuration/scripts and CI
  - `.gitignore`
  - codebase layout/source as needed
- **Optional reads (may not exist):**
  - `GLOSSARY.md`, `docs/adr/`
- **Allowed writes:**
  - `.work/handoff/spec.md` (replaces the existing spec)
  - clear stale `.work/handoff/decision.md`, `.work/handoff/evidence.md`, `.work/handoff/verdict.md`, `.work/run/`, and `.work/scripts/` — when starting a new spec, preserving `.work/ledger/`.
  - `.gitignore`
  - permanent prose — explicitly approved under the permanent-prose policy

## Steps

1. **Launch Two Parallel Fresh-Context Audit Subagents.**
   - **Subagent 1 — Architecture & Code Weeds:**
     - Survey directory layout, import edges, and code for:
       1. **Shallow Modules & Pass-Through Layers:** tiny 1-caller wrappers, types split across files that always change together, overly wide parameter lists.
       2. **Leaky Boundaries & Unparsed Data:** UI/handlers reaching into DB/storage, or raw JSON/`any` passed deep into core logic.
       3. **Weeds Agents Copy:** duplicated helpers, half-finished migrations (old + new APIs coexisting), and excuse comments (`// hack`, `// temporary`, `@ts-ignore`).
   - **Subagent 2 — Permanent Prose & Guardrails:**
     - Read `AGENTS.md`, `GLOSSARY.md` and `docs/adr/` if present, and check scripts/CI, and run the primary check command.
     - Audit every doc strictly against [`../swe-references/permanent-prose.md`](../swe-references/permanent-prose.md):
       1. **`AGENTS.md` Bloat & Drift:** Flag *any* line describing codebase behavior, implementation details, file-by-file summaries, or linter-enforceable rules for **deletion** (it must hold only calibration + navigation map). Verify the check command and layout still match the repo.
       2. **`GLOSSARY.md` & `docs/adr/`:** Flag unused/contradictory terms and unapproved synonym bans, and give every ADR a **keep / rewrite / delete** verdict with one line of why.
       3. **Dead Guardrails:** Flag check scripts unwired from the primary check command, silently disabled rules, or broken remediation messages.

   *Completion criterion:* Both subagents have returned concrete `file:line` findings and doc verdicts.

2. **Present Ranked Cleanup Candidates & Wait for Selection.**
   - Present the top 3–4 highest-leverage candidates (mixing architectural and prose/guardrail findings as warranted):
     - **Architecture targets:** exact files, a concrete seam sketch or description only when useful, why it misleads agents, and the proposed deep module, plus any optional structural check handled separately (via `/skill:spec`, or `/skill:harden` if it is a linter/structural check).
     - **Prose/guardrail targets:** exact `keep / prune / rewrite / delete` verdicts and concrete lines to cut or fix.
   - Ask the user which candidate(s) to act on and wait for their selection.

   *Completion criterion:* Ranked candidates are presented and the user has selected what to execute or prune.

3. **Execute Selection.**
   - **For permanent-prose prunes/edits:** Show the exact lines to delete or edit, obtain explicit per-item approval per [`../swe-references/permanent-prose.md`](../swe-references/permanent-prose.md), apply them directly, and show the updated paths.
   - **For executable refactoring/guardrail work:** Ensure `.work/` is gitignored, clear stale state per the File contract, write the behavior-preserving refactoring plan to `.work/handoff/spec.md` using [`../swe-references/spec-template.md`](../swe-references/spec-template.md), and prompt the user to run `/new` followed by `/skill:execute`.
