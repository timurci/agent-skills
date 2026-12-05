# Personal Software Factory — Onboarding & Workflow Guide

This guide explains how to use the **5 single-responsibility skills** in this `swe/` folder to ship production software without **YOLO vibe-coding** (unverified code) and without **babysitting every step or reading diffs line-by-line**.

For the foundational assumptions, philosophy, and principles from which this suite is derived, read [`PRINCIPLES.md`](PRINCIPLES.md).

---

## 1. The Core Idea in 30 Seconds

Instead of one long, messy chat session where the agent tries to plan, code, review, and invent rules all at once (which causes context pollution, confirmation bias, and premature rules), each skill does **one focused job**.

The skills pass work to each other through a temporary, gitignored folder in your repository called **`.work/`**:
- **`.work/spec.md`** — The blueprint for the current task (written by `spec` or `arch-audit`, or drafted by `execute` for a direct bug/refactor task; read by `execute` and `verify`).
- **`.work/evidence.md`** — The before/after proof receipts and the **60-Second Independent Verification Verdict** (written by `execute`, audited and updated by `verify`).
- **`.work/harden-candidates.md`** — Accumulated mistake patterns across passes that might deserve permanent prevention (written by `verify`, evaluated by `harden`).

Because state lives on disk in `.work/`, you can run **`/new`** (clear context window) between top-level phases so every agent starts with a sharp, fresh context window.

---

## 2. Quick Comparison of the 5 Skills

| Skill | Role / Analogy | When do you run it? | What does it read? | What does it produce? | Writes app code? |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **`/skill:spec`** | **The Architect & Blueprint Writer** | At the **start** of any new feature or fuzzy change. | Your prompt + existing codebase (`AGENTS.md`, `GLOSSARY.md`, `docs/adr/` if present). | Asks 1 question at a time *only* on unresolved Key Decisions → writes **`.work/spec.md`**. | **No** (Zero app code or permanent docs) |
| **`/skill:execute`** | **The Autonomous Builder** | Once `.work/spec.md` is ready, or directly for an obvious small bug/refactor. | **`.work/spec.md`** + Section 5 of **`.work/evidence.md`** (if rework). | Working code + tests + runtime proof receipts in **`.work/evidence.md`**, ending in `READY_FOR_VERIFY`, `NO_OP`, or `ESCALATE`. | **Yes** (Autonomous verifiable slices) |
| **`/skill:verify`** | **The QA Inspector & Auto-Rework Orchestrator** | After `execute` finishes, **before** you commit or merge. | `git diff` + **`.work/spec.md`** + **`.work/evidence.md`**. | Runs 2 fresh-context review subagents + full check gate → auto-dispatches a fresh `worker` subagent for up to 2 rework passes if needed → writes the **60-Second Approval Verdict** into `.work/evidence.md` and future-prevention signals into **`.work/harden-candidates.md`**. | **Orchestrates rework** (via isolated `worker` subagent when needed) |
| **`/skill:harden`** | **The Prevention & Linting Engineer** *(Upgrades tomorrow's line)* | **Only when needed**—after `verify` records Harden Candidates or the agent struggled. | **`.work/harden-candidates.md`** + recent session friction + repo check scripts. | Ranks candidates through the Robust-vs-Stiff filter, then implements only the guardrails you select across Tiers 1–4 (API/type constraint, regression test, linter/check script, or last-resort prose). | **Guardrails only** (checks, API/type constraints, or approved Tier 4 docs) |
| **`/skill:arch-audit`** | **The Codebase Gardener** *(Periodic health check)* | **Occasionally** (e.g., weekly or when a repo feels messy), outside daily feature work. | The whole repository structure, imports, and existing domain docs. | Ranks the top 3–4 shallow/tangled modules or pattern-polluted areas with ASCII diagrams → writes your chosen cleanup target to **`.work/spec.md`**. | **No** (Hands off to `execute`) |

---

## 3. Typical Day-to-Day Workflows

### Workflow A: Building a Feature (The Standard Loop)

1. **Plan & Align on Key Decisions (`spec`)**
   ```text
   /skill:spec Add webhook signature verification and retry logic for Stripe events
   ```
   - The agent silently reads your repo first, then asks you **one question at a time** (with its recommended default in plain English) *only* on unresolved **Key Decisions**: product intent, project scope/audience calibration, and hard-to-reverse trade-offs.
   - It decides reversible module mechanics autonomously, encodes constraints into proposed types and interfaces, and writes the step-by-step blueprint to **`.work/spec.md`**.

2. **Build Autonomously (`execute`)**
   - *(Recommended)* Run `/new` to give the builder a clean context window.
   ```text
   /skill:execute
   ```
   - The agent reads `.work/spec.md` and works through each slice autonomously: establishing the failing behavioral test at the public interface (**Red**), writing the implementation (**Green**), running the real app/CLI, and saving the before/after receipts into **`.work/evidence.md`**.
   - It finishes at `READY_FOR_VERIFY`, returns `NO_OP` when no change is justified, or returns `ESCALATE` when a stopping rule requires your decision.

3. **Verify Without Reading Every Line (`verify`)**
   ```text
   /skill:verify
   ```
   - Launches two isolated reviewer subagents in parallel:
     - **Subagent 1 (Behavior Breaker):** Verifies every requirement in `.work/spec.md`, checks that the coder didn't cheat on tests, and tries to break public behaviors within the spec's contract and scope.
     - **Subagent 2 (Architecture & Harness Auditor):** Checks module boundaries, existing ADRs/glossary alignment, excuse comments (`// hack for timing`), and whether the evidence scripts genuinely assert their results.
   - The orchestrator also runs the full typecheck/lint/test gate.
   - **Automatic rework (up to 2 passes):** If a blocking issue or excuse comment is found, `verify` automatically dispatches a fresh-context `worker` subagent to resolve the findings and re-verifies with fresh subagents before bothering you.
   - You read **Section 5 of `.work/evidence.md`** (takes ~60 seconds):
     - If **`APPROVED`**, the change is ready to commit/merge. If Harden Candidates were recorded, you can optionally run step 4 before deleting `.work/`.
     - If **`CHANGES_REQUIRED`** remains after 2 auto-rework passes, Section 5 explains the remaining blocker for your decision.

4. **Lock In Lessons (`harden` — Optional)**
   - If `verify` recorded Harden Candidates in `.work/harden-candidates.md` (including patterns that recurred across passes or missing check gates), run:
   ```text
   /skill:harden
   ```
   - The agent grounds and ranks the accumulated candidates, drops rules that would make the repo **stiff** instead of **robust**, and presents the surviving proposals. **You choose which proposals, if any, to implement.**
   - For each approved proposal, it implements the highest applicable tier of the Inverted Trust Pyramid: (1) an API/type constraint, (2) a behavioral regression test, (3) a deterministic linter/check with a self-remediating error message wired into your check command, or (4) a strict last-resort update to `AGENTS.md`, `GLOSSARY.md`, or `docs/adr/`.

---

### Workflow B: Fixing a Bug (Fast Path)

If a bug is already clear, you don't need `/skill:spec`:
1. Run `/skill:execute Fix the crash when parsing empty CSV files in the importer`
   - The agent drafts a concise `.work/spec.md` itself, then **must** reproduce the crash ("Before — Red"). If it cannot trigger the bug, it stops and reports **`NO_OP`** instead of inventing speculative code.
   - Once reproduced, it fixes the root cause, captures the passing run ("After — Green"), and writes `.work/evidence.md`.
2. Run `/skill:verify` to confirm the fix, auto-resolve any review findings, and check blast radius.

---

### Workflow C: Periodic Cleanup ("Gardening")

When you've shipped several features and want to make sure the architecture hasn't drifted into spaghetti:
1. Run `/skill:arch-audit`
   - The agent scans for shallow wrapper files, leaky imports and unparsed boundary data, duplicated helpers, half-finished migrations, and excuse comments.
   - It shows you 3–4 high-impact cleanup candidates in plain English with ASCII before/after boundary diagrams.
2. Pick the candidate you like → `arch-audit` writes the behavior-preserving refactoring plan to `.work/spec.md`.
3. Run `/new` → `/skill:execute` → `/skill:verify`, then optionally `/skill:harden` if you want to lock the cleaned boundary with a deterministic check.

---

## 4. What Permanent Artifacts Live in Your Git Repo?

Following the Inverted Trust Pyramid in [`PRINCIPLES.md`](PRINCIPLES.md), most permanent guardrails live in **code, types, tests, and executable check scripts** rather than prose. Permanent prose (Tier 4) is kept strictly minimal and only added with explicit human approval:

1. **Deterministic code & check guardrails (Tiers 1–3):** Strict boundary types, narrow module APIs, behavioral regression tests, and linter/check scripts (with self-remediating agent error messages) wired into a single repository check command.
2. **`AGENTS.md` (<100 lines — Tier 4):** Strictly a short project calibration note (intent, scope, target audience) plus a navigation map (how to run your check command, where top-level folders live). Never a giant wall of rules.
3. **`GLOSSARY.md` *(Optional — Tier 4)*:** A concise dictionary aligning human and agent on niche or domain-specific terms whose meaning differs from standard software vocabulary (without banning acceptable synonyms unless explicitly restricted by you).
4. **`docs/adr/` *(Optional — Tier 4)*:** Short 1-page Architecture Decision Records *only* for user-approved, hard-to-reverse structural choices whose rejected alternatives (*"why we rejected X"*) cannot be expressed in code or checks.

The temporary task artifacts (`.work/spec.md`, `.work/evidence.md`, `.work/harden-candidates.md`, and any task-specific proof scripts) stay in `.work/` (gitignored). Delete them once the task and any desired hardening are complete.
