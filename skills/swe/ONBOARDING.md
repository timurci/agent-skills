# Personal Software Factory — Onboarding

The `swe/` suite splits software development into **5 single-responsibility skills** that hand off via a gitignored **`.work/`** folder so you can `/new` (fresh context) between phases, separating **cross-agent handoff artifacts** from **compact phase memory**:
- **Handoff & feedback artifacts:**
  - **`.work/spec.md`** — Task blueprint written only by `spec` or `audit`; `execute` and `verify` are read-only consumers of this file.
  - **`.work/evidence.md`** — Current before/after receipts, the **60-Second Verification Verdict**, and any `Harden Candidates` (Sections 1–4 by `execute`, Section 5 by `verify`).
- **Compact phase memory (`.work/run/`):**
  - **`.work/run/execute-memory.md`** & **`.work/run/verify-memory.md`** — Pruned, fact-level continuity across `/new` passes (pass count, bug-repro status, contract tests, cleared slices, dead ends), alongside `.work/run/base` and `.work/run/pre-impl.tree`.

For the underlying philosophy, read [`PRINCIPLES.md`](PRINCIPLES.md).

## The 5 Skills

| Skill | Role | When | Output |
| :--- | :--- | :--- | :--- |
| **`/skill:spec`** | Architect | Start of a feature or fuzzy change | Interviews 1 question at a time on Key Decisions → `.work/spec.md` (clears stale `.work/run/` & `evidence.md`) |
| **`/skill:execute`** | Autonomous Execution Orchestrator | After `spec`, or a direct clear bug/refactor prompt | Red/Green slices + `.work/run/execute-memory.md` + runtime proof → `.work/evidence.md` (`READY_FOR_VERIFY` / `NO_OP` / `ESCALATE`) |
| **`/skill:verify`** | QA & Verdict Auditor | Before committing/merging | 2 parallel fresh-context reviewers + full gate + `.work/run/verify-memory.md` → Section 5 verdict in `.work/evidence.md` |
| **`/skill:harden`** | Prevention Engineer | Only when `verify` flags `Harden Candidates` | Filters Robust vs. Stiff, implements user-approved Tiers 1–3 checks |
| **`/skill:audit`** | Repository Auditor | Periodically outside feature work | 2 parallel subagents (architecture/weeds + permanent prose/guardrails) → prunes prose or writes `.work/spec.md` |

## Symlinking into `~/.agents/skills/`

If you symlink each skill individually into `~/.agents/skills/` (e.g., `~/.agents/skills/spec`), also symlink [`swe-references/`](swe-references/) to `~/.agents/skills/swe-references` so relative `../swe-references/...` links resolve identically.

## Authoritative References

- [`PRINCIPLES.md`](PRINCIPLES.md) — philosophy, Inverted Trust Pyramid, and Robust-vs-Stiff rationale.
- [`swe-references/permanent-prose.md`](swe-references/permanent-prose.md) — `AGENTS.md`, `GLOSSARY.md`, and ADR policy.
- [`swe-references/spec-template.md`](swe-references/spec-template.md) — `.work/spec.md` schema.
- [`swe-references/evidence-template.md`](swe-references/evidence-template.md) — `.work/evidence.md` schema.
- [`swe-references/execute-memory-template.md`](swe-references/execute-memory-template.md) — `.work/run/execute-memory.md` schema.
- [`swe-references/verify-memory-template.md`](swe-references/verify-memory-template.md) — `.work/run/verify-memory.md` schema.
