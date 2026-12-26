# Writing Skills in the `swe` Suite

A writing guide for authoring skills under `skills/swe/`: non-obvious rules that are easy to miss. Read [`PRINCIPLES.md`](PRINCIPLES.md) for philosophy and [`ONBOARDING.md`](ONBOARDING.md) for workflow.

- **Single authoritative home per fact:** normative rules live in one place; link to them instead of restating them in another skill, template, or doc.
- **Templates own field schemas; skills own operational behavior:** templates define artifact fields and per-field descriptions; skills define how to fill and consume them without repeating the schema.
- **No duplicated normative rules:** avoid copying rules across skills, templates, and docs—duplicates drift.
- **Shared operational conventions are stated once:** rules shared across skills (`.work/` gitignore gate, temp files, full check gate) live in [`conventions.md`](shared/references/conventions.md); skills link there instead of restating them.
- **Transient artifacts are retired, not accumulated:** `.work/` artifacts bridge phases within a run and are cleared on a new run (except the persistent `.work/ledger/` backlog); permanent non-code truth stays minimal and follows [`shared/references/permanent-prose.md`](shared/references/permanent-prose.md).
- **Cross-iteration ledger is transient evidence, not truth:** `.work/ledger/` persists across iterations but is still transient evidence for periodic `harden`; entries must be change-resilient/invariant-level with latest-commit evidence so they stay meaningful as code changes.
- **Keep skills concise and operational:** state the workflow, gates, and escalation triggers; leave philosophy to `PRINCIPLES.md` and navigation to `ONBOARDING.md`.
