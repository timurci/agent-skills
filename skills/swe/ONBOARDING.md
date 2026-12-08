# Personal Software Factory — Onboarding & Workflow Guide

This guide explains how to use the **5 single-responsibility skills** in this `swe/` folder to ship production software without **YOLO vibe-coding** (unverified code) and without **babysitting every step or reading diffs line-by-line**.

For the foundational assumptions, philosophy, and principles from which this suite is derived, read [`PRINCIPLES.md`](PRINCIPLES.md).

---

## 1. The Core Idea in 30 Seconds

Instead of one long, messy chat session where the agent tries to plan, code, review, and invent rules all at once (which causes context pollution, confirmation bias, and premature rules), each skill does **one focused job**.

The skills pass work to each other through a temporary, gitignored folder in your repository called **`.work/`**:
- **`.work/spec.md`** — The blueprint for the current task (written by `spec` or `audit`, or drafted by `execute` for a direct bug/refactor task; read by `execute` and `verify`).
- **`.work/evidence.md`** — The before/after proof receipts and the **60-Second Independent Verification Verdict** (written by `execute`, audited and updated by `verify`).
- **`.work/harden-candidates.md`** — Accumulated mistake patterns across passes that might deserve permanent prevention (written by `verify`, evaluated by `harden`).

Because state lives on disk in `.work/`, you can run **`/new`** (clear context window) between top-level phases so every agent starts with a sharp, fresh context window.

---

## 2. Quick Comparison of the 5 Skills

| Skill | Role / Analogy | When do you run it? | What does it read? | What does it produce? | Writes app code? |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **`/skill:spec`** | **The Architect & Blueprint Writer** | At the **start** of any new feature or fuzzy change. | Your prompt + existing codebase (`AGENTS.md`, `GLOSSARY.md`, `docs/adr/` if present). | Asks 1 question at a time *only* on unresolved Key Decisions → writes **`.work/spec.md`** and any approved permanent prose. | **No** (Blueprint and permanent prose only) |
| **`/skill:execute`** | **The Autonomous Builder** | Once `.work/spec.md` is ready, or directly for an obvious small bug/refactor. | **`.work/spec.md`** + Section 5 of **`.work/evidence.md`** (if rework). | Working code + tests + runtime proof receipts in **`.work/evidence.md`**, ending in `READY_FOR_VERIFY`, `NO_OP`, or `ESCALATE`. | **Yes** (Autonomous verifiable slices) |
| **`/skill:verify`** | **The QA Inspector & Auto-Rework Orchestrator** | After `execute` finishes, **before** you commit or merge. | `git diff` + **`.work/spec.md`** + **`.work/evidence.md`**. | Runs 2 fresh-context review subagents + full check gate → auto-dispatches a fresh `worker` subagent for up to 2 rework passes if needed → writes the **60-Second Approval Verdict** into `.work/evidence.md` and future-prevention signals into **`.work/harden-candidates.md`**. | **Orchestrates rework** (via isolated `worker` subagent when needed) |
| **`/skill:harden`** | **The Prevention & Linting Engineer** *(Upgrades tomorrow's line)* | **Only when needed**—after `verify` records Harden Candidates or the agent struggled. | **`.work/harden-candidates.md`** + recent session friction + repo check scripts. | Ranks candidates through the Robust-vs-Stiff filter, then implements only the guardrails you select. Prose candidates are routed to `spec`. | **Guardrails only** |
| **`/skill:audit`** | **The Repository Auditor** *(Periodic health check)* | **Occasionally** (e.g., weekly or when a repo feels messy), outside daily feature work. | The whole repository structure, imports, existing domain docs, and check scripts. | Ranks the top 3–4 cleanup candidates with ASCII diagrams — including permanent docs and guardrails that no longer earn their keep → writes your chosen executable cleanup target to **`.work/spec.md`**. | **No** (Hands off to `execute`; prose changes go through `spec`) |

---

## 3. Typical Day-to-Day Workflows

### Workflow A: Building a Feature (The Standard Loop)

1. **Plan & Align on Key Decisions (`spec`)**
   ```text
   /skill:spec Add webhook signature verification and retry logic for Stripe events
   ```
   - The agent silently reads your repo first, then asks you **one question at a time** (with its recommended default in plain English) *only* on unresolved **Key Decisions**: product intent, project scope/audience calibration, and hard-to-reverse trade-offs.
   - It decides reversible module mechanics autonomously, encodes constraints into proposed types and interfaces, and writes the step-by-step blueprint to **`.work/spec.md`**.
   - Any permanent-prose proposals follow the suite's [authoritative policy](spec/references/permanent-prose.md).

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
   - For each approved proposal, it implements the highest applicable tier of the Inverted Trust Pyramid and wires executable checks into your check command.
   - Prose candidates follow the [authoritative policy](spec/references/permanent-prose.md).

---

### Workflow B: Fixing a Bug (Fast Path)

If a bug is already clear, you don't need `/skill:spec`:
1. Run `/skill:execute Fix the crash when parsing empty CSV files in the importer`
   - The agent drafts a concise `.work/spec.md` itself, then **must** reproduce the crash ("Before — Red"). If it cannot trigger the bug, it stops and reports **`NO_OP`** instead of inventing speculative code.
   - Once reproduced, it fixes the root cause, captures the passing run ("After — Green"), and writes `.work/evidence.md`.
2. Run `/skill:verify` to confirm the fix, auto-resolve any review findings, and check blast radius.

---

### Workflow C: Periodic Cleanup ("Gardening")

When you've shipped several features and want to make sure the repository hasn't drifted into spaghetti:
1. Run `/skill:audit`
   - The agent scans for shallow wrapper files, leaky imports and unparsed boundary data, duplicated helpers, half-finished migrations, and excuse comments.
   - It also checks permanent prose and guardrails under the [authoritative policy](spec/references/permanent-prose.md), including whether check scripts are still wired in and still firing.
   - It shows you 3–4 high-impact cleanup candidates in plain English with ASCII before/after boundary diagrams.
2. Pick the candidate you like → `audit` writes the behavior-preserving refactoring plan to `.work/spec.md`. Prose candidates follow the [authoritative policy](spec/references/permanent-prose.md).
3. For executable work, run `/new` → `/skill:execute` → `/skill:verify`, then optionally `/skill:harden` if you want to lock the cleaned boundary with a deterministic check.

---

## 4. Where the Authoritative Rules Live

- [`PRINCIPLES.md`](PRINCIPLES.md) — the philosophy, Inverted Trust Pyramid, and Robust-vs-Stiff rationale.
- [`references/permanent-prose.md`](spec/references/permanent-prose.md) — permanent-prose ownership, approval, content, ADR policy, and audit criteria.
- [`references/spec-template.md`](spec/references/spec-template.md) — the `.work/spec.md` schema.
- [`references/evidence-template.md`](verify/references/evidence-template.md) — the `.work/evidence.md` schema.

The temporary task artifacts (`.work/spec.md`, `.work/evidence.md`, `.work/harden-candidates.md`, and any task-specific proof scripts) stay in `.work/` (gitignored). Delete them once the task and any desired hardening are complete.
