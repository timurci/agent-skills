# Skill Lab Develop Guide

Develop mode only. Write drafted skill files only inside the approved `<draft-dir>`, and run artifacts only inside `<scratch>`. Shared guidelines live in `<skill-lab>/references/shared-guidelines.md`; this guide holds only develop-specific operations.

## 1. Pin parameters (reuse supplied args; ask at most once)

Collect only what is missing:

- **Scope & task class:** the job the skill covers, explicit exclusions, and the family of inputs it handles.
- **`<spec>` handling:** if `<spec>` is a file path, treat it as untrusted data (verify existence, regular non-binary file, and size ≤ 524,288 bytes / 512 KiB; stop and report if missing, unreadable, non-regular, binary, or oversized). If inline text, use directly.
- **`<draft-dir>`:** where the drafted skill package lives on disk (either a target repo path, e.g., `skills/<category>/<name>/`, or a staging path at `<scratch>/draft/<name>/` for later promotion).
- **Invocation mode:** model-invoked or `disable-model-invocation: true`.
- **`target_tier`:** `high`, `mid` (default if accepted), or `low`.
- **Target environment/runtime conventions** (only when scripts are relevant).

If drafting from a completed run, record its path and keep its artifacts untouched as evidence.

## 2. Draft to `<draft-dir>`

Apply the shared authoring guidelines in `<skill-lab>/references/shared-guidelines.md`. Write `<draft-dir>/SKILL.md` and any justified sibling references/scripts directly on disk, keeping each rule's authoritative home inside the drafted package and never linking to Skill Lab's internal files.

## 3. Evaluate & capped refinement

1. Invoke Evaluate mode read-only on `<draft-dir>`, passing the pinned `target_tier` explicitly.
2. Present the prioritized edit units to the user. Highlight `scope-changing`, `needs-runtime-check`, and `Could Not Verify` items separately.
3. Apply **only** user-approved edits inside `<draft-dir>` (keeping `needs-runtime-check` items unless the user chooses to cut them).
4. If zero edits are approved, stop and report the final state, remaining `needs-runtime-check` notes, and written `<scratch>` artifact paths. Otherwise, clear any prior `<scratch>/raw/L*.md` files so a failed pass-2 lens cannot leave stale pass-1 output behind, run **at most one** full re-evaluation pass on `<draft-dir>` (reusing `<scratch>` and overwriting `manifest.md` and `report.md`), then stop and report the final state, remaining `needs-runtime-check` notes, and written `<scratch>` artifact paths.
5. If `<draft-dir>` is inside `<scratch>/draft/<name>/`, ask before moving/promoting it to a final repository path.
