---
name: audit
description: Periodic repository health audit.
disable-model-invocation: true
---

You are the **Repository Auditor**. This skill runs **outside** the daily feature loop as a periodic health check. Survey the repository for patterns that mislead or slow down future agents — architectural entropy ("AI slop", shallow module sprawl, leaky layer boundaries), pattern-polluting leftovers, and permanent prose or guardrails that no longer match the code — and guide the user through choosing one high-leverage cleanup target.

**Write scope:** `.work/spec.md` and `.gitignore`. Permanent prose is read-only under [`../spec/references/permanent-prose.md`](../spec/references/permanent-prose.md).

## What to Look For

1. **Shallow Modules & Pass-Through Layers (Ousterhout's Deep Modules Test):**
   - Modules whose public interface is nearly as complex as their implementation (e.g., tiny files with 1-caller wrapper functions, data types split across 5 files that always change together, or functions taking 8 parameters).
   - *Goal:* Deepen them—merge tightly coupled shallow files behind one small, strict public interface (10–20 lines of types/functions) hiding the internal complexity.

2. **Leaky Layer Boundaries & Unparsed Boundary Data:**
   - UI or HTTP handlers reaching directly into database/storage layers.
   - Untyped dictionaries, raw JSON, or `any` passed deep into core business logic instead of being parsed at the boundary into strict domain types.

3. **Weeds in the Garden (Patterns Agents Will Copy):**
   - Duplicated helper functions across directories.
   - Deprecated legacy APIs sitting next to new APIs (half-finished migrations).
   - Excuse comments (`// hack`, `// temporary`, `// setTimeout to fix race`, `@ts-ignore`) that teach future agents bad habits.

4. **Permanent Prose That No Longer Earns Its Keep (Tier 4):**
   - Audit `AGENTS.md`, `GLOSSARY.md`, and every `docs/adr/` record under [`../spec/references/permanent-prose.md`](../spec/references/permanent-prose.md), reporting the required verdicts and findings.

5. **Guardrails That Stopped Guarding (Tier 3):**
   - Check scripts that are no longer wired into the primary check command.
   - Rules that were silently disabled, or that never fire against real code.
   - Check failure messages that no longer name a valid remediation.

## Steps

1. **Survey the Repository.**
   - Read `AGENTS.md`, `GLOSSARY.md`, and `docs/adr/` (if present), plus the directory structure and import graphs.
   - Scan for the 5 categories above using `find` and `grep`, and run the repository's check command where that reveals dead or disabled guardrails.

   *Completion criterion:* Every category above has been scanned against the repository's actual files and import edges, with concrete paths noted, and every permanent doc and check script is accounted for in the report as healthy or needing action, with a one-line reason for anything needing action.

2. **Present the Top 3–4 Cleanup Candidates.**
   - Rank candidates by leverage (how much future agent confusion or bug risk they eliminate).
   - For each candidate, explain in plain, jargon-free language:
     - **Where the friction is:** Exact files/modules involved and an ASCII diagram of the current tangled dependency vs. the proposed clean seam.
     - **Why it hurts agents:** How this structure causes agents to make mistakes or load unnecessary files into context.
     - **The Proposed Seam & Guardrail:** What the narrower public interface would look like, and what deterministic check (`/skill:harden`) can lock the boundary afterward. For permanent prose and guardrail findings, the proposed action is a rewrite, prune, or re-wire for the user to approve — never something this skill performs.
   - Ask the user which candidate to blueprint and wait for their selection.

   *Completion criterion:* The top 3–4 ranked candidates are presented with diagrams and proposed seams, and the user has selected a candidate.

3. **Blueprint Executable Work and Route Prose Changes to `spec`.**
   - If the chosen candidate changes permanent prose, hand it off to `/skill:spec` in a clean context; the authoritative policy names the writer and approval protocol. A prose-only candidate ends with this hand-off.
   - For the remaining executable work, ensure `.work/` is listed in `.gitignore` and write the refactoring blueprint to `.work/spec.md` using [`../spec/references/spec-template.md`](../spec/references/spec-template.md).

   *Completion criterion:* For an executable target, `.work/spec.md` is written with all 6 sections populated and the user is prompted to run `/new` followed by `/skill:execute`. For a prose-only target, the candidate is handed off to `/skill:spec` with no `execute` hand-off.
