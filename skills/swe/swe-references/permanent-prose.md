# ADRs and other permanent prose

Authoritative policy for `AGENTS.md`, `GLOSSARY.md`, and `docs/adr/`. Most tasks need **zero** changes here; source code, types, tests, and check scripts are the primary truth.

## Scope of Each File

- **`AGENTS.md` (<80 lines):** Project calibration (intent, scope, target audience) and navigation map (check command, top-level layout) **only**. Never record codebase behavior, implementation details, file-by-file explanations, or rules enforceable by types/linters.
- **`GLOSSARY.md`:** Divergent domain vocabulary whose project meaning differs from standard software terms. Define terms without banning acceptable synonyms unless the user explicitly restricts them.
- **`docs/adr/NNNN-slug.md`:** One file per irreversible architectural or methodological choice (no title heading, no date) that a fresh agent would plausibly reconsider. Must state *why X and not Y* using rationale stated by the user—never restate what code/types/checks already enforce, and never record temporary constraints.

### ADR Format
```markdown
**Governs:** <paths, modules, or commands>

<Context: 2–3 sentences from planning.>

<Why X and not Y: the alternative a fresh agent would reach for, and the durable consequence of adopting it.>

**Reconsider when:** <observable condition that flips this.>
```

## Approval Protocol

Every addition, edit, or deletion to `AGENTS.md`, `GLOSSARY.md`, or `docs/adr/` requires **explicit per-item user approval**:
1. Show the exact **full draft** (or exact lines to prune/delete).
2. Wait for an explicit yes for each item (approval of a spec or another item does not carry over).
3. When a decision changes, replace the ADR in place rather than appending history.

## Audit Criteria (Used by `/skill:audit`)

- **`AGENTS.md`:** Flag any line describing codebase behavior, implementation patterns, or linter-enforceable rules for **deletion**. Verify the check command and layout still match the repo.
- **`GLOSSARY.md`:** Flag unused terms, definitions contradicting current code, or unapproved synonym bans.
- **`docs/adr/`:** Verdict each record **keep / rewrite / delete**:
  1. Still matches the code.
  2. Trigger still real (a fresh agent would still reach for the rejected alternative).
  3. Rationale still durable and not already visible in types, tests, or check remediation messages.
  4. Flag any two contradicting records.
