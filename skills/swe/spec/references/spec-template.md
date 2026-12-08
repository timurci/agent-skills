# Task Spec: <Title>

## 1. Intent & Outcome
<What becomes true for the user or system when this task is complete, calibrated to the project's scope and target audience.>

## 2. Scope & Non-Goals
- **In Scope:** <Exact modules, directories, or behaviors to create/modify.>
- **Non-Goals:** <What the execution agent must leave untouched.>

## 3. Module Seams & Boundary Types
- **Public Seam / Interface:** <Exact types, schemas, or function signatures at the module boundary.>
- **Boundary Parsing:** <Where untrusted input (CLI, HTTP, DB, config, external API) is parsed into strict internal types.>
- **Relevant ADRs:** <Paths to any governing `docs/adr/` files if present, including any ADR approved during planning, or "None".>

## 4. Ordered Verifiable Slices
1. **Slice 1 — <Name>:**
   - *Red test / baseline seam test:* <What observable public behavior test fails first (for features/bugs) or locks existing behavior (for behavior-preserving refactors).>
   - *Implementation:* <Minimal change to turn or keep the seam test green.>
   - *Verification command:* `<exact command>`
2. **Slice 2 — <Name>:**
   - ...

## 5. Runtime Verification & Evidence Required
- **Gate Command:** `<e.g., make check / npm test>`
- **Runtime Proof:** <How the agent must run the real artifact (CLI command, local server request, Playwright/browser snapshot) and what output to capture in `.work/evidence.md`.>

## 6. Stopping & Escalation Rules
- Return `NO_OP` if: <e.g., bug cannot be reproduced before touching code, or behavior already exists.>
- Return `ESCALATE` if: <e.g., an external dependency contract contradicts Section 3, or a destructive schema change is required.>
