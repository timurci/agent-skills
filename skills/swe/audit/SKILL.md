---
name: audit
description: Repository health audit using parallel subagents across architecture, code weeds, permanent prose, and guardrails. Use periodically outside feature work.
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
  - `.work/handoff/spec.md` (via [`spec-template.md`](../swe-references/spec-template.md))
  - temporary scratch files under `.work/tmp/` or `/tmp/<iteration-id>/`
  - `.gitignore`
  - permanent prose — explicitly approved under the permanent-prose policy

## Steps

1. **Launch Two Parallel Fresh-Context Audit Subagents.**
   - Both subagents put any temporary files under `.work/tmp/` or `/tmp/<iteration-id>/`.
   - **Subagent 1 — Architecture & Code Weeds:**
     - Survey directory layout, import edges, and code for:
       1. **Shallow Modules & Pass-Through Layers:** tiny 1-caller wrappers, types split across files that always change together, overly wide parameter lists.
       2. **Leaky Boundaries & Unparsed Data:** UI/handlers reaching into DB/storage, or raw JSON/`any` passed deep into core logic.
       3. **Weeds Agents Copy:** duplicated helpers, half-finished migrations (old + new APIs coexisting), and excuse comments (`// hack`, `// temporary`, `@ts-ignore`).
   - **Subagent 2 — Permanent Prose & Guardrails:**
     - Read `AGENTS.md`, `GLOSSARY.md` and `docs/adr/` if present, and check scripts/CI, and run the primary check command if one exists.
     - Apply the **Audit Criteria** in [`../swe-references/permanent-prose.md`](../swe-references/permanent-prose.md) to `AGENTS.md`, `GLOSSARY.md`, and `docs/adr/`.
     - **Dead / Stiff Guardrails:** Flag check scripts unwired from the primary check command, silently disabled rules, broken remediation messages, or checks that lock down incidental details and block valid refactoring.

   _Completion criterion:_ Both subagents have returned concrete `file:line` findings and doc verdicts.

2. **Present Ranked Cleanup Candidates & Wait for Selection.**
   - Present the top 3–4 highest-leverage candidates (mixing architectural and prose/guardrail findings as warranted):
     - **Architecture targets:** exact files, a concrete seam sketch or description only when useful, why it misleads agents, and the proposed deep module. New linter/structural guardrails are outside audit scope; note them for `/skill:harden`.
     - **Prose and existing-guardrail targets:** exact `keep / prune / rewrite / delete` verdicts and concrete lines to cut or fix.
   - Ask the user which candidate(s) to act on and wait for their selection.

   _Completion criterion:_ Ranked candidates are presented and the user has selected what to execute or prune.

3. **Execute Selection.**
   - **For permanent-prose prunes/edits:** Show the exact lines to delete or edit, obtain explicit per-item approval per [`../swe-references/permanent-prose.md`](../swe-references/permanent-prose.md), apply them directly, and show the updated paths.
   - **For executable refactoring work:** Ensure `.work/` is gitignored, write the refactoring/cleanup plan to `.work/handoff/spec.md` per [`spec-template.md`](../swe-references/spec-template.md), then prompt the user to run `/new` followed by `/skill:execute`.
