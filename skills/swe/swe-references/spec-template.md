# Task Spec: <Title>

<!--
Spec-writing guide — shared by `/skill:spec`, `/skill:audit`, and `/skill:harden`; delete this block in the filled spec:
1. If an existing spec records an `Iteration ID`, remove `/tmp/<previous-id>/` if present (best effort) before clearing stale state.
2. Clear stale `.work/handoff/`, `.work/run/`, `.work/scripts/`, and `.work/tmp/` — preserving `.work/ledger/`.
3. Run `$SKILL/../swe-references/work.sh init` and copy its stdout verbatim into the `Iteration ID:` header below.
4. Write the filled spec to `.work/handoff/spec.md`.
-->

**Iteration ID:** <value printed by `work.sh init` when this spec is written; used for global temporary files under `/tmp/<id>/`>

## 1. Intent & Outcome

<What becomes true when complete, calibrated to project scope and target audience.>

## 2. Scope & Non-Goals

- **In Scope:** <Exact modules, directories, or behaviors to create/modify.>
- **Non-Goals:** <What the execution agent must leave untouched.>

## 3. Module Seams & Boundary Types

- **Public Seam / Interface:** <Exact types, schemas, or function signatures at the module boundary.>
- **Boundary Parsing:** <Where untrusted input (CLI, HTTP, DB, config, external API) is parsed into strict internal types.>
- **Relevant ADRs:** <Paths to governing `docs/adr/` files, or "None".>

## 4. Ordered Verifiable Slices

1. **Slice 1 — <Name>:**
   - _Red test / baseline seam test:_ <Observable public behavior test that fails first (features/bugs) or locks existing behavior (refactors).>
   - _Implementation:_ <Minimal change to turn or keep the seam test green.>
   - _Verification command:_ `<exact command>`

## 5. Runtime Verification & Evidence Required

- **Gate Command:** `<e.g., make check / npm test>`
- **Runtime Proof:** <How to run the real artifact (CLI, server request, browser trace) and what one-line result signature — plus any unique non-rerunnable trace artifact path — to record in `.work/handoff/evidence.md` §3.>

## 6. Stopping & Escalation Rules

_Only per-task triggers beyond the generic invariants in `/skill:execute`; omit generic rules such as unreproducible-bug `NO_OP` or spec/ADR-contradiction `ESCALATE` — `execute` already applies those._

- Return `NO_OP` if: <task-specific trigger beyond the invariants, e.g. the requested behavior already exists.>
- Return `ESCALATE` if: <task-specific trigger beyond the invariants, e.g. a destructive schema change is required.>
