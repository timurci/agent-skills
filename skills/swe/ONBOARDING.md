# Personal Software Factory — Onboarding

The `swe/` skills hand off via a gitignored **`.work/`** folder so every phase boundary prompts `/new` (fresh context) before running the next skill—including `execute`→`verify` and `verify`→`execute`. All `.work/` contents are transient, not permanent repository truth.

- **Handoff artifacts (`.work/handoff/`):**
  - **`.work/handoff/spec.md`** — Task blueprint written only by `spec`, `audit`, or `harden`; read-only for `execute` and `verify`. Schema: [`swe-references/spec-template.md`](swe-references/spec-template.md)
  - **`.work/handoff/evidence.md`** — Current before/after receipts, authored only by `execute`; its Terminal State is the sole authoritative pass outcome. Schema: [`swe-references/evidence-template.md`](swe-references/evidence-template.md)
  - **`.work/handoff/verdict.md`** — 60-second verification verdict authored only by `verify`: verdict, blocking/advisory findings, commands & evidence executed, residual uncertainty, and merge danger/blast radius. Schema: [`swe-references/verdict-template.md`](swe-references/verdict-template.md)
  - **`.work/handoff/decision.md`** — Human-authored escalation resolution, consumed by `execute` and `verify` when present. Schema: [`swe-references/decision-template.md`](swe-references/decision-template.md)
- **Persistent cross-iteration ledger (`.work/ledger/`):**
  - **`.work/ledger/patterns.md`** — Gitignored cross-iteration transient backlog of grounded prevention candidates, preserved across iterations and new specs; not permanent repository truth. `verify` appends/updates entries with change-resilient invariant-level patterns, distinct-iteration counts, latest short commit, and evidence pointer; `harden` consumes and resolves entries periodically. Schema: [`swe-references/patterns-template.md`](swe-references/patterns-template.md)
- **Run state (`.work/run/`):** recorded pass commits in `.work/run/passes.jsonl`, managed by [`swe-references/work.sh`](swe-references/work.sh) (`init`, `iteration-id`, `record`, `get`, `diff`, `squash`, `undo`). `spec` runs `init` when writing a fresh spec; `execute` records passes; `verify` diffs `base..latest` from the recorded passes and, on approval, offers `squash` to a single commit. Proof scripts live under `.work/scripts/` (retained for `verify`, cleared with stale artifacts on a new `spec` run). Temporary scratch files for any skill or subagent follow [`swe-references/conventions.md`](swe-references/conventions.md).

## The 5 Skills

| Skill | Role | When | Output |
| :--- | :--- | :--- | :--- |
| **`/skill:spec`** | Architect | Start of a feature or fuzzy change | Interviews 1 question at a time on Key Decisions → `.work/handoff/spec.md` (clears all stale `.work/` state; preserves `.work/ledger/`; runs `work.sh init` and records the iteration ID in the spec header) |
| **`/skill:execute`** | Autonomous Execution Orchestrator | After `spec` | Red/Green slices + runtime proof → `.work/handoff/evidence.md` (`READY_FOR_VERIFY` / `NO_OP` / `ESCALATE`), recording each pass commit via `work.sh record` (tests checkpoint pass undone before the final pass on the clean path) |
| **`/skill:verify`** | QA & Verdict Auditor | Before committing/merging | 2 parallel fresh-context reviewers + full gate over the `base..latest` pass diff → `.work/handoff/verdict.md` (60-second verdict pinned to the reviewed pass, with blocking/advisory findings and residual uncertainty; on `APPROVED`, offers `work.sh squash` + single commit or keeping the pass commits) and appends grounded prevention candidates to `.work/ledger/patterns.md` |
| **`/skill:harden`** | Prevention & Guardrail Designer (linters/structural checks and permanent prose only) | Periodically/on-demand outside daily feature work (when `.work/ledger/` has relevant patterns or documented friction exists) | Evaluates/filters observed patterns (Robust vs. Stiff), gets approval → applies approved permanent-prose edits directly; writes `.work/handoff/spec.md` for approved executable guardrail work (`/new` + `/skill:execute`/`/skill:verify`); resolves consumed ledger entries |
| **`/skill:audit`** | Repository Auditor | Periodically outside feature work | 2 parallel subagents (architecture/weeds + permanent prose/existing guardrails) → prunes prose or writes `.work/handoff/spec.md` for maintainability refactoring/cleanup |

## Symlinking into `~/.agents/skills/`

If you symlink each skill individually into `~/.agents/skills/` (e.g., `~/.agents/skills/spec`), also symlink [`swe-references/`](swe-references/) to `~/.agents/skills/swe-references` so relative `../swe-references/...` links resolve identically. `swe-references/` already includes `work.sh`; no separate symlink is needed for the helper.
