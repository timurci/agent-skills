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
- **Runtime Proof:** <How to run the real artifact (CLI, server request, browser trace) and what output to capture in `.work/handoff/evidence.md`.>

## 6. Stopping & Escalation Rules
- Return `NO_OP` if: <e.g., bug cannot be reproduced before touching code, or behavior already exists.>
- Return `ESCALATE` if: <e.g., an external dependency contract contradicts Section 3, or a destructive schema change is required.>
