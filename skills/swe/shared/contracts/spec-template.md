# Task Spec: <Title>

<!-- Pure schema for `.work/handoff/spec.md` (delete this comment in filled files). Do not log agreements or rejected alternatives here; `/skill:plan` owns those in `.work/memory/plan.md`. -->

**Iteration ID:** <`work.sh init` stdout for a fresh spec, or `work.sh iteration-id` on a revisit. Used for `/tmp/<id>/`.>
**Plan Revision:** <omit unless this is a sanctioned continuation: `supersedes PLAN_REQUIRED pass:<N>` | `supersedes PLAN_REQUIRED no pass` | `supersedes verdict pass:<N>`.>

## 1. Intent & Outcome

<What becomes true when complete, calibrated to project scope and target audience.>

## 2. Scope & Non-Goals

- **In Scope:** <Exact modules, directories, or behaviors to create/modify.>
- **Non-Goals:** <Adjacent behaviors and surfaces this iteration does not claim.>

## 3. Module Seams & Boundary Types

- **Public Seam / Interface:** <Exact types, schemas, or function signatures at the module boundary; or `None` for a check-only task.>
- **Boundary Parsing:** <Where untrusted input is parsed into strict internal types and cleaned of invalid values once (note any missing/`null`/`NaN` values intentionally preserved as domain data); or `None` for a check-only task.>
- **Relevant ADRs:** <Paths to governing `docs/adr/` files, or `None`.>

## 4. Ordered Verifiable Slices

1. **Slice 1 — <Name>:**
   - _Red test / baseline seam test:_ <Observable public behavior test that fails first (features/bugs), locks existing behavior (refactors), or rejects the targeted mistake (check-only guard).>
   - _Implementation:_ <Minimal change to turn or keep the seam test green; for a check-only task, the wiring into the check command.>
   - _Verification command:_ `<exact command>`

## 5. Runtime Verification & Evidence Required

- **Gate Command:** `<single full-gate command; for a guard task, the existing command it wires into or the new unified command>`
- **Runtime Proof:** <How to run the real artifact (CLI, server request, UI trace) or guard command, and the expected one-line result signature — mark any unique non-rerunnable trace as `non-rerunnable: <path>`.>

## 6. Stopping & Escalation Rules

_Task-specific triggers only; omit generic invariants already owned by `/skill:execute`._

- Return `NO_OP` if: <task-specific trigger, e.g. requested behavior already exists.>
- Return `PLAN_REQUIRED` if: <task-specific trigger requiring plan revision.>
