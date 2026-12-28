# Task Spec: <Title>

<!--
Spec-writing guide — shared by `/skill:plan`, `/skill:audit`, and `/skill:harden`; delete this block in the filled spec:
1. Set `Iteration ID` per conventions: `work.sh init` stdout for a new plan iteration or a fresh audit/harden spec, or `work.sh iteration-id` on a plan revisit with an existing id.
2. On a sanctioned revisit of a `PLAN_REQUIRED` iteration or a verify-driven spec/design revision, set `Plan Revision` so `/skill:execute` recognizes the revised spec as the continuation; otherwise omit the line.
3. Write the filled spec to `.work/handoff/spec.md`. This file is the finalized plan. Do not mark what was explicitly agreed or log rejected alternatives here; `/skill:plan` records those in `.work/memory/plan.md`.
-->

**Iteration ID:** <`work.sh init` stdout for a new plan iteration or a fresh audit/harden spec; `work.sh iteration-id` on a plan revisit. Used for `/tmp/<id>/`.>
**Plan Revision:** <only on a sanctioned revisit of `PLAN_REQUIRED` (`supersedes PLAN_REQUIRED pass:<N>` or `supersedes PLAN_REQUIRED no pass`) or a verify-driven spec/design revision (`supersedes verdict pass:<N>` using the verdict's `Reviewed:` pass); otherwise omit this line.>

## 1. Intent & Outcome

<What becomes true when complete, calibrated to project scope and target audience.>

## 2. Scope & Non-Goals

- **In Scope:** <Exact modules, directories, or behaviors to create/modify.>
- **Non-Goals:** <Adjacent behaviors and surfaces this iteration does not claim.>

## 3. Module Seams & Boundary Types

- **Public Seam / Interface:** <Exact types, schemas, or function signatures at the module boundary; or "None" for a check-only task.>
- **Boundary Parsing:** <Where untrusted input (CLI, HTTP, DB, config, external API, loaded tables/files) is parsed into strict internal types and cleaned of invalid values once (note any missing/null/`NaN` values intentionally preserved as domain data); or "None" for a check-only task.>
- **Relevant ADRs:** <Paths to governing `docs/adr/` files, or "None".>

## 4. Ordered Verifiable Slices

1. **Slice 1 — <Name>:**
   - _Red test / baseline seam test:_ <Observable public behavior test that fails first (features/bugs), locks existing behavior (refactors), or rejects the targeted mistake (linter/structural guard).>
   - _Implementation:_ <Minimal change to turn or keep the seam test green; for a check-only task, the wiring into the check command.>
   - _Verification command:_ `<exact command>`

## 5. Runtime Verification & Evidence Required

- **Gate Command:** `<single full-gate command; for a guard task, the existing command the check is wired into or the new unified command>`
- **Runtime Proof:** <How to run the real artifact (CLI, server request, browser trace) or the guard command, and what one-line result signature — plus any unique non-rerunnable trace path explicitly marked "non-rerunnable: <path>" — to record in `.work/handoff/evidence.md` §3.>

## 6. Stopping & Escalation Rules

_Only per-task triggers beyond the generic invariants in `/skill:execute`; omit generic rules such as unreproducible-bug `NO_OP` or spec/ADR-change `PLAN_REQUIRED` — `execute` already applies those._

- Return `NO_OP` if: <task-specific trigger beyond the invariants, e.g. the requested behavior already exists.>
- Return `PLAN_REQUIRED` if: <task-specific trigger beyond the invariants that requires plan revision.>
