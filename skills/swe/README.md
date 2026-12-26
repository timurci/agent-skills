# Software Engineering Skills

A five-skill software factory. The daily feature loop is `plan → execute → verify`; `harden` and `audit` run periodically outside it. Work passes through a gitignored `.work/` folder so each phase starts with fresh context.

- [`plan/`](plan/) — interview on Key Decisions and write a finalized `.work/handoff/spec.md`. `.work/memory/plan.md` keeps explicit agreements and rejected alternatives for a revisit of this iteration.
- [`execute/`](execute/) — autonomously implement the spec with Red-Green proof.
- [`verify/`](verify/) — review the diff in fresh context and produce a verdict.
- [`harden/`](harden/) — periodically turn grounded patterns into guardrails and permanent prose.
- [`audit/`](audit/) — periodic repository health audit.

## Documentation

- [`ONBOARDING.md`](ONBOARDING.md) — end-to-end workflow, handoff artifacts, and how to run the skills.
- [`PRINCIPLES.md`](PRINCIPLES.md) — philosophy and design rationale.
- [`WRITING.md`](WRITING.md) — writing guidelines for authoring skills in this suite.
- [`shared/references/`](shared/references/) — shared templates and conventions.
- [`shared/scripts/`](shared/scripts/) — shared helper scripts, including `work.sh`.

Each skill links the specific shared files it needs under its own `references/` and `scripts/` directories.
