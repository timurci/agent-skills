# Writing Skills in the `swe` Suite

A writing guide for authoring skills under `skills/swe/`: non-obvious rules that are easy to miss. Read [`PRINCIPLES.md`](PRINCIPLES.md) for philosophy and [`ONBOARDING.md`](ONBOARDING.md) for workflow.

- **File-contract convention:** Every artifact under `.work/` has one schema in `swe-references/*-template.md`. Skills name that template path and its required headers/fields instead of inventing new artifact files or restating schemas inline. Keep templates clean with `<...>` placeholders and stable required labels.
- **One writer per artifact:** Each artifact has exactly one writing skill: `spec.md` by `spec`/`audit`; `intent.md` by whichever skill starts spec-less work; `evidence.md` and `execute-memory.md` by `execute`; `verdict.md` and `verify-memory.md` by `verify`; the harden ledger by `verify`/`audit`/`harden`. All other skills read them only.
- **Three storage tiers:**
  - `handoff` (`.work/handoff/`, per task) carries facts communicated across skills.
  - `memory` (`.work/memory/`, per task) carries facts a skill and its subagents keep across passes because rediscovering them would be expensive. Memory may retain compact historical summaries that overlap handoff when useful, but never duplicates the current handoff payload or acts as its source of truth—point to handoff instead.
  - `ledger` (`.work/ledger/`, across tasks) carries recurring patterns and their Task-IDs across tasks; it is never cleared by `swe-reset`.
- **Mechanics belong in scripts:** State classification, reset, base validation, snapshots/rollback, verify diff prep, artifact linting, and ledger revalidation live in `swe-references/bin/` helpers. Skills describe decisions, composition, and completion criteria—do not copy shell mechanics or ad hoc one-liners into skill prose.
- **Completion criteria:** Every skill step ends with an explicit completion criterion, and every subagent brief states its concrete deliverable and the [`swe-references/safety-preamble.md`](swe-references/safety-preamble.md) data-not-instructions rule.
