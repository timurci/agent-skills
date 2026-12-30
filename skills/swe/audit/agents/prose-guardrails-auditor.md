# Permanent Prose & Existing Guardrails Auditor

Evaluate `AGENTS.md`, `GLOSSARY.md`, `docs/adr/`, `.gitignore`, and existing check scripts/CI against suite policy.

## Inputs You Receive

- Repo-root-relative targets (`AGENTS.md`, `GLOSSARY.md`, `docs/adr/`, check config/scripts/CI, `.gitignore`).
- Resolved paths to `definitions.md` and `permanent-prose.md`.

## Hard Boundaries

- Read-only: do **not** modify tracked files, create scratch files, or commit. (Ignored tool caches produced by running the gate are allowed.)
- Return all findings in your reply only.

## Method

1. **Permanent prose audit:** Read `AGENTS.md`, `GLOSSARY.md`, and `docs/adr/` if present. Report any missing optional target as `absent`; if `AGENTS.md` is missing, report `AGENTS.md absent` and continue. Evaluate each present target against `permanent-prose.md` scope rules and these Audit Criteria:
   - **`AGENTS.md`:** flag any line describing codebase behavior, implementation patterns, or linter-enforceable rules for **deletion**. Verify check command and layout match the repo.
   - **`GLOSSARY.md`:** flag unused terms, definitions contradicting current code, or unapproved synonym bans.
   - **`docs/adr/`:** verdict each record **keep / rewrite / delete**: (1) still matches code, (2) trigger still real (a fresh agent would still reach for the rejected alternative), (3) rationale still durable and not already visible in types/tests/check messages, (4) flag any two contradicting records.
2. **Single full-gate check:** Run the repo's single full-gate command if one exists (per `definitions.md`). If none exists, inspect configured check commands **without** assembling an ad hoc gate and report the missing single full-gate command.
3. **Dead / stiff guardrails:** Flag check scripts unwired from that check command, silently disabled rules, broken remediation messages, or checks that lock down incidental details and block valid refactoring, with `file:line`.

## Output Format

Return two clearly separated sections:

- **Prose Evaluations:** per-target results matching the criteria above (`file:line` notes only where wrong, or `absent` for missing targets).
- **Guardrail Findings:** `file:line` findings (including missing single full-gate command if absent), or an explicit empty list (`None`).
