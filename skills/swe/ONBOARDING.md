# Personal Software Factory — Onboarding

The `swe/` suite splits software development into **5 single-responsibility skills** that hand off via a gitignored **`.work/`** folder so every phase boundary prompts `/new` (fresh context) before running the next skill—including `execute`→`verify` and `verify`→`execute`/`harden`—separating **cross-agent handoff artifacts**, **compact phase memory**, and **run state**:
- **Handoff artifacts (`.work/handoff/`):**
  - **`.work/handoff/spec.md`** — Task blueprint written only by `spec`, `audit`, or `harden`; `execute` and `verify` are read-only consumers of this file. Schema: [`swe-references/spec-template.md`](swe-references/spec-template.md)
  - **`.work/handoff/evidence.md`** — Current before/after receipts, authored only by `execute`. Its Terminal State is the sole authoritative pass outcome. Schema: [`swe-references/evidence-template.md`](swe-references/evidence-template.md)
  - **`.work/handoff/verdict.md`** — **60-Second Verification Verdict**, authored only by `verify`; includes advisory findings, exact commands/evidence executed, and residual uncertainty/what could not be verified. Consumed by `execute` and the human merge decision. Schema: [`swe-references/verdict-template.md`](swe-references/verdict-template.md)
  - **`.work/handoff/decision.md`** — Human-authored escalation resolution, consumed by `execute` and `verify` when present. Schema: [`swe-references/decision-template.md`](swe-references/decision-template.md)
  - **`.work/handoff/harden-candidates.md`** — Harden Candidates with recurrence counts, authored only by `verify`; consumed only by `harden` (never by `execute`). Schema: [`swe-references/harden-candidates-template.md`](swe-references/harden-candidates-template.md)
  - **Stale state:** a new `spec` run or Pass 1 clears all stale handoff state (including `decision.md`) along with transient artifacts.
- **Compact phase memory (`.work/memory/`):**
  - **`.work/memory/execute-memory.md`** & **`.work/memory/verify-memory.md`** — Pruned, same-skill fact-level continuity across `/new` passes (pass count, bug-repro status, contract tests, dead ends, cleared items, compact pass history), per the two-storage-tier rule in [`WRITING.md`](WRITING.md). Schemas: [`execute-memory-template.md`](swe-references/execute-memory-template.md) / [`verify-memory-template.md`](swe-references/verify-memory-template.md)
- **Run state (`.work/run/`):** `base`, pre/post-implementation snapshots, and temporary indexes/deltas/diffs. Proof scripts live under `.work/scripts/` (retained for `verify`, cleared with other stale transient artifacts on a new spec/Pass 1, and never carried across tasks); temporary review scripts under `.work/tmp/` are removed before returning.

Transient workflow artifacts are retired rather than accumulated as permanent repository truth; permanent prose stays minimal, and verification always remains independent of the implementation session.

For the underlying philosophy, read [`PRINCIPLES.md`](PRINCIPLES.md).

## The 5 Skills

| Skill | Role | When | Output |
| :--- | :--- | :--- | :--- |
| **`/skill:spec`** | Architect | Start of a feature or fuzzy change | Interviews 1 question at a time on Key Decisions → `.work/handoff/spec.md` (resets stale `.work/` state) |
| **`/skill:execute`** | Autonomous Execution Orchestrator | After `spec`, or a direct clear bug/refactor prompt | Red/Green slices + `.work/memory/execute-memory.md` + runtime proof → `.work/handoff/evidence.md` (`READY_FOR_VERIFY` / `NO_OP` / `ESCALATE`) |
| **`/skill:verify`** | QA & Verdict Auditor | Before committing/merging | 2 parallel fresh-context reviewers + full gate + `.work/memory/verify-memory.md` → `.work/handoff/verdict.md` (60-second verdict: advisory findings, exact commands/evidence executed, residual uncertainty/what could not be verified) + `.work/handoff/harden-candidates.md` |
| **`/skill:harden`** | Prevention & Guardrail Designer | When `.work/handoff/harden-candidates.md` lists candidates or documented session friction exists | Evaluates/filters observed mistake patterns (Robust vs. Stiff), gets user approval → applies explicitly approved permanent-prose changes directly; for approved executable guardrail work writes `.work/handoff/spec.md` for `/new` + `/skill:execute`/`/skill:verify` (never edits code/linters directly) |
| **`/skill:audit`** | Repository Auditor | Periodically outside feature work | 2 parallel subagents (architecture/weeds + permanent prose/guardrails) → prunes prose or writes `.work/handoff/spec.md` |

## Symlinking into `~/.agents/skills/`

If you symlink each skill individually into `~/.agents/skills/` (e.g., `~/.agents/skills/spec`), also symlink [`swe-references/`](swe-references/) to `~/.agents/skills/swe-references` so relative `../swe-references/...` links resolve identically.

## Authoritative References

- [`PRINCIPLES.md`](PRINCIPLES.md) — philosophy, Inverted Trust Pyramid, and Robust-vs-Stiff rationale.
- [`WRITING.md`](WRITING.md) — non-obvious writing guidelines for authoring skills in the suite.
- [`swe-references/permanent-prose.md`](swe-references/permanent-prose.md) — `AGENTS.md`, `GLOSSARY.md`, and ADR policy.
