# Personal Software Factory — Onboarding

The `swe/` suite splits software development into **5 single-responsibility skills** that hand off via a gitignored **`.work/`** folder so every phase boundary prompts `/new` (fresh context) before running the next skill—including `execute`→`verify` and `verify`→`execute`. The daily feature loop is `spec → execute → verify`; `harden` and `audit` run periodically outside it. All `.work/` contents are transient, not permanent repository truth.

- **Handoff artifacts (`.work/handoff/`):**
  - **`.work/handoff/spec.md`** — Task blueprint written only by `spec`, `audit`, or `harden`; read-only for `execute` and `verify`. Schema: [`swe-references/spec-template.md`](swe-references/spec-template.md)
  - **`.work/handoff/evidence.md`** — Current before/after receipts, authored only by `execute`; its Terminal State is the sole authoritative pass outcome. Schema: [`swe-references/evidence-template.md`](swe-references/evidence-template.md)
  - **`.work/handoff/verdict.md`** — 60-second verification verdict authored only by `verify`: verdict, blocking/advisory findings, commands & evidence executed, residual uncertainty, and merge danger/blast radius. Schema: [`swe-references/verdict-template.md`](swe-references/verdict-template.md)
  - **`.work/handoff/decision.md`** — Human-authored escalation resolution, consumed by `execute` and `verify` when present. Schema: [`swe-references/decision-template.md`](swe-references/decision-template.md)
  - **Stale state:** a new `spec` run clears stale handoff state (including `decision.md`) and transient run artifacts, preserving `.work/ledger/`.
- **Persistent cross-iteration ledger (`.work/ledger/`):**
  - **`.work/ledger/patterns.md`** — Gitignored cross-iteration transient backlog of grounded prevention candidates, preserved across iterations and new specs; not permanent repository truth. `verify` appends/updates entries with change-resilient invariant-level patterns, distinct-iteration counts, latest short commit, and evidence pointer; `harden` consumes and resolves entries periodically. Schema: [`swe-references/patterns-template.md`](swe-references/patterns-template.md)
- **Run state (`.work/run/`):** `base` and snapshots/diffs managed by [`swe-references/work.sh`](swe-references/work.sh) (`base`, `check-base`, `diff`, `snapshot`, `changed`). Proof scripts live under `.work/scripts/` (retained for `verify`, cleared with stale artifacts on a new `spec` run); temporary review scripts under `.work/tmp/` are removed before returning.

For the underlying philosophy, read [`PRINCIPLES.md`](PRINCIPLES.md).

## The 5 Skills

| Skill | Role | When | Output |
| :--- | :--- | :--- | :--- |
| **`/skill:spec`** | Architect | Start of a feature or fuzzy change | Interviews 1 question at a time on Key Decisions → `.work/handoff/spec.md` (resets stale handoff/run state; preserves `.work/ledger/`) |
| **`/skill:execute`** | Autonomous Execution Orchestrator | After `spec`, or a direct clear bug/refactor prompt | Red/Green slices + runtime proof → `.work/handoff/evidence.md` (`READY_FOR_VERIFY` / `NO_OP` / `ESCALATE`) |
| **`/skill:verify`** | QA & Verdict Auditor | Before committing/merging | 2 parallel fresh-context reviewers + full gate → `.work/handoff/verdict.md` (60-second verdict with blocking/advisory findings and residual uncertainty) and appends grounded prevention candidates to `.work/ledger/patterns.md` |
| **`/skill:harden`** | Prevention & Guardrail Designer (linters/structural checks and permanent prose only) | Periodically/on-demand outside daily feature work (when `.work/ledger/` has relevant patterns or documented friction exists) | Evaluates/filters observed patterns (Robust vs. Stiff), gets approval → applies approved permanent-prose edits directly; writes `.work/handoff/spec.md` for approved executable guardrail work (`/new` + `/skill:execute`/`/skill:verify`); resolves consumed ledger entries |
| **`/skill:audit`** | Repository Auditor | Periodically outside feature work | 2 parallel subagents (architecture/weeds + permanent prose/guardrails) → prunes prose or writes `.work/handoff/spec.md` |

## Symlinking into `~/.agents/skills/`

If you symlink each skill individually into `~/.agents/skills/` (e.g., `~/.agents/skills/spec`), also symlink [`swe-references/`](swe-references/) to `~/.agents/skills/swe-references` so relative `../swe-references/...` links resolve identically. `swe-references/` already includes `work.sh`; no separate symlink is needed for the helper.

## Authoritative References

- [`PRINCIPLES.md`](PRINCIPLES.md) — philosophy, Inverted Trust Pyramid, and Robust-vs-Stiff rationale.
- [`WRITING.md`](WRITING.md) — non-obvious writing guidelines for authoring skills in the suite.
- [`swe-references/work.sh`](swe-references/work.sh) — shared helper for `.work/run/` base, diff, and snapshot state.
- [`swe-references/permanent-prose.md`](swe-references/permanent-prose.md) — `AGENTS.md`, `GLOSSARY.md`, and ADR policy.
