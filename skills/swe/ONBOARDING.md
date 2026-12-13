# Personal Software Factory — Onboarding

The `swe/` suite splits software development into **5 single-responsibility skills** that hand off via a gitignored **`.work/`** folder so you can `/new` (fresh context) between phases:
- **`.work/spec.md`** — Task blueprint (written by `spec` or `audit`, or drafted by `execute` for a direct bug/refactor).
- **`.work/evidence.md`** — Before/after receipts, the **60-Second Verification Verdict**, and any `Harden Candidates` (Sections 1–4 by `execute`, Section 5 by `verify`).

For the underlying philosophy, read [`PRINCIPLES.md`](PRINCIPLES.md).

## The 5 Skills

| Skill | Role | When | Output |
| :--- | :--- | :--- | :--- |
| **`/skill:spec`** | Architect | Start of a feature or fuzzy change | Interviews 1 question at a time on Key Decisions → `.work/spec.md` |
| **`/skill:execute`** | Autonomous Builder | After `spec`, or directly for a clear bug/refactor | Red/Green slices + runtime proof → `.work/evidence.md` (`READY_FOR_VERIFY` / `NO_OP` / `ESCALATE`) |
| **`/skill:verify`** | QA & Rework Orchestrator | Before committing/merging | 2 parallel fresh-context reviewers + full gate + up to 2 auto-rework passes → Section 5 verdict in `.work/evidence.md` |
| **`/skill:harden`** | Prevention Engineer | Only when `verify` flags `Harden Candidates` | Filters Robust vs. Stiff, implements user-approved Tiers 1–3 checks |
| **`/skill:audit`** | Repository Auditor | Periodically outside feature work | 2 parallel subagents (architecture/weeds + permanent prose/guardrails) → prunes prose or writes `.work/spec.md` |

## Symlinking into `~/.agents/skills/`

If you symlink each skill individually into `~/.agents/skills/` (e.g., `~/.agents/skills/spec`), also symlink [`swe-references/`](swe-references/) to `~/.agents/skills/swe-references` so relative `../swe-references/...` links resolve identically.

## Authoritative References

- [`PRINCIPLES.md`](PRINCIPLES.md) — philosophy, Inverted Trust Pyramid, and Robust-vs-Stiff rationale.
- [`swe-references/permanent-prose.md`](swe-references/permanent-prose.md) — `AGENTS.md`, `GLOSSARY.md`, and ADR policy.
- [`swe-references/spec-template.md`](swe-references/spec-template.md) — `.work/spec.md` schema.
- [`swe-references/evidence-template.md`](swe-references/evidence-template.md) — `.work/evidence.md` schema.
