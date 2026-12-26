---
name: audit
description: Repository health audit using parallel subagents across architecture, code weeds, permanent prose, and guardrails. Use periodically outside feature work.
disable-model-invocation: true
---

You are the **Repository Auditor**. Surface architectural entropy, pattern-polluting code, bloated or stale permanent prose (`AGENTS.md`, `GLOSSARY.md`, `docs/adr/`), and broken guardrails.

Shared operational conventions: `$SKILL/../swe-references/conventions.md`. `$SKILL` = this skill's directory as loaded (e.g. `~/.agents/skills/swe/audit`); all other paths are repo-root-relative. Below, `work.sh` is that shorthand.

**File contract:**

- **Required reads:**
  - `AGENTS.md` (if present; report absent if missing)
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
- **Allowed `work.sh` commands:** `init` (once, immediately before writing a fresh spec, per conventions)

## Steps

1. **Launch Two Parallel Fresh-Context Audit Subagents.**
   - Do not run `init` during the survey. Both subagents are read-only: they must not modify tracked files or write scratch files; findings come back in the subagent reply only. Running the gate may create ignored tool caches; tracked files stay untouched. Give both subagents the resolved paths they need: repo-root-relative targets plus the resolved paths to `conventions.md` and `permanent-prose.md`.
   - **Subagent 1 — Architecture & Code Weeds:**
     - Survey directory layout, import edges, and code for:
       1. **Shallow Modules & Pass-Through Layers:** tiny 1-caller wrappers, types split across files that always change together, overly wide parameter lists.
       2. **Leaky Boundaries & Unparsed Data:** UI/handlers reaching into DB/storage, or raw JSON/`any` passed deep into core logic.
       3. **Weeds Agents Copy:** duplicated helpers, half-finished migrations (old + new APIs coexisting), and excuse comments (per conventions).
     - Return a list of `file:line` findings or an explicit empty list; make no edits.
   - **Subagent 2 — Permanent Prose & Guardrails:**
     - Read `AGENTS.md`, `GLOSSARY.md` / `docs/adr/` if present, check configuration/scripts/CI, and `.gitignore`; apply the Audit Criteria in the resolved `permanent-prose.md` to those targets. Report a missing optional target as `absent`; if `AGENTS.md` is missing report `AGENTS.md absent` and continue.
     - Run the repo's single full-gate command if one exists (per conventions); otherwise inspect the configured check commands without assembling an ad hoc gate, and report the missing single full-gate command. Do not edit tracked files or write scratch.
     - **Dead / Stiff Guardrails:** Flag check scripts unwired from that check command, silently disabled rules, broken remediation messages, or checks that lock down incidental details and block valid refactoring, with `file:line`.
     - Return prose evaluations per `permanent-prose.md` (flagged lines for `AGENTS.md`, flagged terms for `GLOSSARY.md`, `keep / rewrite / delete` per `docs/adr/` record, or `absent` for a missing optional target), plus guardrail `file:line` findings or an explicit empty list.

   _Completion criterion:_ Both subagents returned with no writes. Architecture: a list of `file:line` findings or an explicit empty list. Prose: per-target evaluations matching `permanent-prose.md`, with `file:line` notes only where wrong. Guardrails: `file:line` findings or an explicit empty list.

2. **Present Ranked Cleanup Candidates & Wait for Selection.**
   - If neither subagent returned a candidate, say so and stop. Otherwise present the top 3–4 highest-leverage candidates (mixing architectural and prose/guardrail findings as warranted):
     - **Architecture targets:** exact files, a concrete seam sketch or description only when useful (the single interface callers should use plus the wrappers, split types, or duplicate helpers it absorbs), and why it misleads agents. Do not propose another pass-through. New linter/structural guardrails are outside audit scope; note them for `/skill:harden`.
     - **Prose and existing-guardrail targets:** exact evaluations per `permanent-prose.md` (flagged lines/terms, ADR record verdicts) and concrete lines to cut or fix, or guardrail `file:line` findings. Mention missing optional targets separately as `absent`.
   - Ask the user which candidate(s) to act on and wait for their selection. Selection is not approval for prose edits; prose still needs the exact-text per-item approval in Step 3. If the user selects none, say so and stop.

   _Completion criterion:_ If there were no candidates or the user selected none, you have said so and stopped. Otherwise ranked candidates are presented and the user has selected what to execute or prune.

3. **Execute Selection.**
   - **For permanent-prose prunes/edits:** Per the approval protocol in `$SKILL/../swe-references/permanent-prose.md`, show the exact full draft (or the exact lines to prune or delete), wait for an explicit yes on each item, apply only those items, and show the updated paths. If prose edits were applied and executable work was also selected, tell the user to commit those edits now; do not run `init` or start executable work until they are committed.
   - **For executable work** (refactoring, or an existing check script, CI entry, or remediation message): do not edit check scripts, CI, or any other tracked file here. Apply the `.work/` gitignore gate per conventions. If an open iteration exists, confirm with the user before `init` (it clears that state except `.work/ledger/`). Run `work.sh init` immediately before writing the spec, write the plan to `.work/handoff/spec.md` per `$SKILL/../swe-references/spec-template.md`, then prompt the user to run `/new` followed by `/skill:execute`.
