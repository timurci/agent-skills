# Personal Software Factory — Onboarding

The `swe/` suite splits software development into **5 single-responsibility skills** that hand off via a gitignored **`.work/`** folder so you can `/new` (fresh context) between phases, separating **cross-agent handoff artifacts**, **compact phase memory**, and **run state**:
- **Handoff artifacts (`.work/handoff/`):**
  - **`.work/handoff/spec.md`** — Task blueprint written only by `spec` or `audit`; `execute` and `verify` are read-only consumers of this file. Schema: [`swe-references/spec-template.md`](swe-references/spec-template.md)
  - **`.work/handoff/evidence.md`** — Current before/after receipts, authored only by `execute`. Its Terminal State is the sole authoritative pass outcome. Schema: [`swe-references/evidence-template.md`](swe-references/evidence-template.md)
  - **`.work/handoff/verdict.md`** — **60-Second Verification Verdict**, authored only by `verify`; consumed by `execute` and the human merge decision. Schema: [`swe-references/verdict-template.md`](swe-references/verdict-template.md)
  - **`.work/handoff/harden-candidates.md`** — Harden Candidates with recurrence counts, authored only by `verify`; consumed only by `harden` (never by `execute`). Schema: [`swe-references/harden-candidates-template.md`](swe-references/harden-candidates-template.md)
- **Compact phase memory (`.work/memory/`):**
  - **`.work/memory/execute-memory.md`** & **`.work/memory/verify-memory.md`** — Pruned, same-skill fact-level continuity across `/new` passes (pass count, bug-repro status, contract tests, dead ends, cleared items, compact pass history), per the two-storage-tier rule in [`WRITING.md`](WRITING.md). Schemas: [`execute-memory-template.md`](swe-references/execute-memory-template.md) / [`verify-memory-template.md`](swe-references/verify-memory-template.md)
- **Run state (`.work/run/`):** `base`, pre/post-implementation snapshots, and temporary indexes/deltas/diffs. Proof scripts live under `.work/scripts/` (retained for `verify`); temporary review scripts under `.work/tmp/` are removed before returning.

For the underlying philosophy, read [`PRINCIPLES.md`](PRINCIPLES.md).

## The 5 Skills

| Skill | Role | When | Output |
| :--- | :--- | :--- | :--- |
| **`/skill:spec`** | Architect | Start of a feature or fuzzy change | Interviews 1 question at a time on Key Decisions → `.work/handoff/spec.md` (resets stale `.work/` state) |
| **`/skill:execute`** | Autonomous Execution Orchestrator | After `spec`, or a direct clear bug/refactor prompt | Red/Green slices + `.work/memory/execute-memory.md` + runtime proof → `.work/handoff/evidence.md` (`READY_FOR_VERIFY` / `NO_OP` / `ESCALATE`) |
| **`/skill:verify`** | QA & Verdict Auditor | Before committing/merging | 2 parallel fresh-context reviewers + full gate + `.work/memory/verify-memory.md` → `.work/handoff/verdict.md` + `.work/handoff/harden-candidates.md` |
| **`/skill:harden`** | Prevention Engineer | Only when `.work/handoff/harden-candidates.md` lists candidates | Filters Robust vs. Stiff, implements user-approved Tiers 1–3 checks |
| **`/skill:audit`** | Repository Auditor | Periodically outside feature work | 2 parallel subagents (architecture/weeds + permanent prose/guardrails) → prunes prose or writes `.work/handoff/spec.md` |

## Symlinking into `~/.agents/skills/`

If you symlink each skill individually into `~/.agents/skills/` (e.g., `~/.agents/skills/spec`), also symlink [`swe-references/`](swe-references/) to `~/.agents/skills/swe-references` so relative `../swe-references/...` links resolve identically.

## Authoritative References

- [`PRINCIPLES.md`](PRINCIPLES.md) — philosophy, Inverted Trust Pyramid, and Robust-vs-Stiff rationale.
- [`WRITING.md`](WRITING.md) — non-obvious writing guidelines for authoring skills in the suite.
- [`swe-references/permanent-prose.md`](swe-references/permanent-prose.md) — `AGENTS.md`, `GLOSSARY.md`, and ADR policy.
