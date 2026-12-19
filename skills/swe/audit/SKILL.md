---
name: audit
description: Repository health audit using parallel subagents across architecture, code weeds, permanent prose, and guardrails. Use periodically outside feature work.
disable-model-invocation: true
---

You are the **Repository Auditor**. Surface architectural entropy, pattern-polluting code, bloated or stale permanent prose (`AGENTS.md`, `GLOSSARY.md`, `docs/adr/`), and broken guardrails.

Shared operational conventions: `$SKILL/../swe-references/conventions.md`. `$SKILL` = this skill's directory as loaded (e.g. `~/.agents/skills/swe/audit`); all other paths are repo-root-relative.

**File contract:**

- **Required reads:**
  - `AGENTS.md`
  - repo check configuration/scripts and CI
  - `.gitignore`
  - codebase layout/source as needed
- **Optional reads (may not exist):**
  - `GLOSSARY.md`, `docs/adr/`
- **Allowed writes:**
  - `.work/handoff/spec.md` (via `$SKILL/../swe-references/spec-template.md`)
  - temporary files per conventions
  - `.gitignore`
  - permanent prose — explicitly approved under `$SKILL/../swe-references/permanent-prose.md`
- **Allowed `work.sh` commands:** `init` (when writing a fresh spec, per `$SKILL/../swe-references/spec-template.md`), `iteration-id`

## Steps

1. **Launch Two Parallel Fresh-Context Audit Subagents.**
   - Point out to both subagents which locations are allowed for temporary files.
   - **Subagent 1 — Architecture & Code Weeds:**
     - Survey directory layout, import edges, and code for:
       1. **Shallow Modules & Pass-Through Layers:** tiny 1-caller wrappers, types split across files that always change together, overly wide parameter lists.
       2. **Leaky Boundaries & Unparsed Data:** UI/handlers reaching into DB/storage, or raw JSON/`any` passed deep into core logic.
       3. **Weeds Agents Copy:** duplicated helpers, half-finished migrations (old + new APIs coexisting), and excuse comments (`// hack`, `// temporary`, `@ts-ignore`).
   - **Subagent 2 — Permanent Prose & Guardrails:**
     - Read the prose/check inputs per the file contract, and run the primary check command if one exists.
     - Apply the **Audit Criteria** in `$SKILL/../swe-references/permanent-prose.md` to `AGENTS.md`, `GLOSSARY.md`, and `docs/adr/`.
     - **Dead / Stiff Guardrails:** Flag check scripts unwired from the primary check command, silently disabled rules, broken remediation messages, or checks that lock down incidental details and block valid refactoring.

   _Completion criterion:_ Both subagents have returned concrete `file:line` findings and doc verdicts.

2. **Present Ranked Cleanup Candidates & Wait for Selection.**
   - Present the top 3–4 highest-leverage candidates (mixing architectural and prose/guardrail findings as warranted):
     - **Architecture targets:** exact files, a concrete seam sketch or description only when useful, why it misleads agents, and the proposed deep module. New linter/structural guardrails are outside audit scope; note them for `/skill:harden`.
     - **Prose and existing-guardrail targets:** exact `keep / prune / rewrite / delete` verdicts and concrete lines to cut or fix.
   - Ask the user which candidate(s) to act on and wait for their selection.

   _Completion criterion:_ Ranked candidates are presented and the user has selected what to execute or prune.

3. **Execute Selection.**
   - **For permanent-prose prunes/edits:** Per `$SKILL/../swe-references/permanent-prose.md` approval protocol, show the exact lines, obtain explicit per-item approval, apply directly, and show the updated paths.
   - **For executable refactoring work:** Apply the `.work/` gitignore gate per conventions, write the refactoring/cleanup plan to `.work/handoff/spec.md` per `$SKILL/../swe-references/spec-template.md`, then prompt the user to run `/new` followed by `/skill:execute`.
