---
name: harden
description: Evaluate cross-iteration prevention patterns, design user-approved linter/structural guardrails or permanent prose. Use periodically or on demand when the ledger has patterns, the user quotes session friction, or the repo lacks a single full-gate command.
disable-model-invocation: true
---

You are the **Prevention & Guardrail Designer** (orchestrator-only: no subagent fan-out). Evaluate grounded patterns, get explicit approval, apply approved permanent prose directly, or emit one `.work/handoff/spec.md` for approved linters/structural checks. (`$SKILL` = loaded skill dir.)

**Scope:** **Linters / structural checks** and **permanent prose** (last resort) only. Drop candidates requiring types/module-API design or behavioral regression tests with a one-line reason (handled by `/skill:plan` or `/skill:audit`).

**File contract:**
- **Required reads:** `AGENTS.md` (report absent if missing), repo check-command config, `.gitignore`, recent commits.
- **Optional reads:** `.work/ledger/patterns.md`, `GLOSSARY.md`, `docs/adr/`.
- **Allowed writes:** `.work/handoff/spec.md`, `.work/ledger/patterns.md` (housekeeping), `.gitignore`, scratch per `definitions.md`, explicitly approved permanent prose.
- **Allowed `work.sh` commands:** `status`, `init` (once before fresh spec), `iteration-id`, `help`.

## Spine

1. **Preflight, admit & re-ground candidates at `HEAD`.**
   - Run `$SKILL/modes/preflight.md` (`gitignore_mode: ensure`, `require_iteration: none`, `definitions: $SKILL/references/definitions.md`). Read file-contract inputs.
   - **Admit only:** (a) a ledger entry re-observed at `HEAD`, (b) a review finding/friction event quoted in the user message (`file:line`, command output, or concrete friction—do not search the repo for logs), or (c) a missing single full-gate command (per `$SKILL/references/definitions.md`).
   - Re-ground from invariant description + latest evidence using recent commits only for line numbers/evidence; merge overlaps per `$SKILL/references/patterns-template.md`.
   - **Robust-vs-Stiff filter:** drop anything that calcifies incidental details, blocks valid refactoring, or over-promotes a one-off. Remove ungrounded, stale, stiff, taste-based, speculative, or out-of-scope entries from `.work/ledger/patterns.md` with a 1-line reason. If nothing remains, say so and stop; do not invent candidates.

2. **Present ranked proposals (max 3–5) & wait for approval.**
   - Rank: missing single full-gate command → recurring observed mistakes → permanent prose (last resort).
   - For each proposal show: `[check | prose]` 1-sentence summary + evidence, **Why robust (not stiff)**, and **Proposed guard** (smallest named linter rule/script whose failure names rule/why/fix, or exact full prose draft / prune lines per `$SKILL/references/permanent-prose.md`). List dropped out-of-scope items with 1-line reasons.
   - Wait for per-item approve/reject/defer. (Shown exact prose satisfies `permanent-prose.md` approval.) If none approved, remove explicitly rejected entries, leave deferred ones, write nothing else, and stop.

3. **Execute approvals & update ledger.**
   - Remove explicitly rejected entries from `.work/ledger/patterns.md`.
   - Follow `$SKILL/modes/apply-prose-or-spec.md` (`mode: prose-or-spec`, `drafts_shown: true`, `rerun_skill: /skill:harden`).
   - Before stopping, remove resolved entries from `.work/ledger/patterns.md` **only** for items actually executed this turn (applied prose or emitted spec). Leave deferred, unselected, and un-emitted check entries in place (including when stopping after prose edits for a re-run, or if the user declines `work.sh init` on an open iteration).
   - When writing the check-only `.work/handoff/spec.md`, fill:
     - Under `Intent, Scope & Non-Goals`: `Scope` = check scripts / check-command wiring in scope (concrete pointers, or `None` if obvious from check text).
     - Under `Public Interfaces & Ingestion Boundary`: `Public Interfaces` and `Ingestion Boundary` = `None`.
     - Under `Acceptance Criteria`: one `AC-N` per approved check (or distinct rejection behavior) in `Given/When/Then` form (`When` runs the guard, `Then` = non-zero exit naming rule/why/fix on targeted mistake and exit 0 on clean code once wired into `Gate Command`), each carrying `Guard Command: <exact command>` and omitting `Manual Verification`.
     - Under `Gate, Runtime Proof & Stop Conditions`: `Gate Command` = existing check command wired into (or new unified full-gate command); `Runtime Proof` = `N/A` (check-only guard task); `NO_OP Trigger` / `PLAN_REQUIRED Trigger` as applicable (or `None`).
