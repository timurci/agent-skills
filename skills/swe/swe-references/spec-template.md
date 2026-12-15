# Task Spec: <Title>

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
   - *Red test / baseline seam test:* <Observable public behavior test that fails first (features/bugs) or locks existing behavior (refactors).>
   - *Implementation:* <Minimal change to turn or keep the seam test green.>
   - *Verification command:* `<exact command>`

## 5. Runtime Verification & Evidence Required
- **Gate Command:** `<e.g., make check / npm test>`
- **Runtime Proof:** <How to run the real artifact (CLI, server request, browser trace) and what one-line result signature — plus any unique non-rerunnable trace artifact path — to record in `.work/handoff/evidence.md` §3.>

## 6. Stopping & Escalation Rules
_Only per-task triggers beyond the generic invariants in `/skill:execute`; omit generic rules such as unreproducible-bug `NO_OP` or spec/ADR-contradiction `ESCALATE` — `execute` already applies those._

- Return `NO_OP` if: <task-specific trigger beyond the invariants, e.g. the requested behavior already exists.>
- Return `ESCALATE` if: <task-specific trigger beyond the invariants, e.g. a destructive schema change is required.>
