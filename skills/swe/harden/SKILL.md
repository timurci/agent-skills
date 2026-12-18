---
name: harden
description: Evaluate cross-iteration prevention patterns, design user-approved linter/structural guardrails or permanent prose. Use periodically or on demand when the ledger has patterns or session friction is documented.
disable-model-invocation: true
---

You are the **Prevention & Guardrail Designer**. Evaluate prevention candidates from the persistent cross-iteration ledger (`.work/ledger/patterns.md`), specific documented session friction, and the current repository, and act only on what the user approves. You design linter/structural check guardrails for fresh-context implementation via `.work/handoff/spec.md` and directly apply only explicitly approved permanent-prose changes.

**Scope:** Only **Linters & Structural Checks** and **Permanent Prose** (strict last resort). Candidates that would require types/module-API design or behavioral regression tests are out of harden scope: drop each with a one-line reason (normal `/skill:spec` or `/skill:audit` can handle those).

**File contract:**

- **Required reads:**
  - `.work/ledger/patterns.md` if present — grounded, change-resilient prevention candidates across iterations, per [`../swe-references/patterns-template.md`](../swe-references/patterns-template.md). It is a gitignored **transient cross-iteration backlog**, NOT permanent repository truth.
  - recent commits
  - repo check-command configuration (`package.json`, `Makefile`, CI)
  - `.gitignore`
  - source files and current violations as needed
- **Allowed writes:**
  - `.work/handoff/spec.md` (via [`spec-template.md`](../swe-references/spec-template.md))
  - temporary scratch files under `.work/tmp/` or `/tmp/<iteration-id>/`
  - `.work/ledger/patterns.md` — remove entries filtered out in Step 1 (ungrounded, stale/unobservable, false-positive, or stiff) without user approval; merge overlapping entries (combining distinct-iteration counts, keeping the latest short commit and evidence pointer) before removing duplicates; remove entries resolved by an approved guardrail plan/prose change or explicitly rejected by the user; leave deferred/unapproved entries in place. Guardrail/prose implementations still require explicit user approval (Steps 2–3).
  - `.gitignore`
  - permanent prose — explicitly approved under the permanent-prose policy

## Robust-vs-Stiff Filter

Drop any candidate that **makes the repo stiff** (calcifies incidental details, blocks valid refactoring, or over-promotes a one-off correction) rather than **robust** (protects a real invariant or boundary). Prefer the smallest guard that protects the invariant; permanent prose is a last resort satisfying [`../swe-references/permanent-prose.md`](../swe-references/permanent-prose.md).

## Steps

1. **Inspect Sources & Re-Ground Candidates at HEAD.**
   - Any temporary scratch files go under `.work/tmp/`.
   - Read `.work/ledger/patterns.md` if present, recent commits/session friction, and the repo's check-command configuration (`package.json`, `Makefile`, CI). Flag a missing unified check command as an issue (automatically Priority #1).
   - **Admission rule:** Keep only candidates grounded in an observed occurrence—a ledger entry re-observed at `HEAD`, a review finding with `file:line`/command output, or a specific documented friction event. Remove ungrounded, taste-based, or speculative candidates from the ledger with a one-line reason.
   - Re-ground every admitted candidate at current `HEAD` using the invariant-level pattern description plus its latest evidence; because ledger entries persist across code changes, remove stale/no-longer-observable entries rather than trusting old line numbers. Merge overlapping entries into one (combining distinct-iteration counts; keep the latest short commit and evidence pointer) and remove false positives or stiff rules. Note recurrence from distinct iterations when present in the ledger; no separate counter file is required.

2. **Present Ranked Proposals (Max 3–5) & Wait for Approval.**
   - Rank by leverage (missing unified gate → recurring observed mistakes → permanent prose as last resort).
   - For each proposal, show:
     - `[check | prose]` one-sentence summary + `file:line`/command evidence.
     - **Why robust (not stiff):** the invariant protected.
     - **Tier & proposed guard:** smallest guard (or full draft under [`../swe-references/permanent-prose.md`](../swe-references/permanent-prose.md) if prose). List out-of-scope candidates (types/module-API design or behavioral regression tests) as dropped with their one-line reason.
   - Ask the user which proposals to approve and wait for their selection.

   _Completion criterion:_ Grounded proposals are presented and the user has approved specific items.

3. **Execute Approval: Spec Approved Checks or Apply Approved Prose.**
   - **Linters & structural checks (approved Tier 3 — existing linter rules or small deterministic structural check scripts wired into the primary check command, with a self-remediating error naming what failed, why, and what to use instead):** Route implementation through a fresh-context spec:
     - Ensure `.work/` is gitignored (`git check-ignore -q .work/`); if not, add `.work/` to `.gitignore`.
     - Write the approved plan to `.work/handoff/spec.md` per [`spec-template.md`](../swe-references/spec-template.md). Include:
       - the expected target-failure/detection baseline proof — the red script/linter run proving the guard rejects/detects the targeted mistake (or existing-violation baseline);
       - the check wiring command (wire the linter/check into the primary check command);
       - the verification command.
         This lets `/skill:execute` bracket Before/After proof and `/skill:verify` independently verify it.
     - Update `.work/ledger/patterns.md` to remove entries resolved by the approved plan; leave deferred/unapproved entries in place.
     - Prompt the user to run `/new` followed by `/skill:execute` (execution and evidence, then proceed via `/skill:verify`).
   - **Permanent prose (explicitly approved items only):** Follow [`../swe-references/permanent-prose.md`](../swe-references/permanent-prose.md) — show the exact full draft or lines to delete/edit, obtain explicit per-item approval, apply the change directly, and show the updated paths (same pattern as `/skill:audit`). Update `.work/ledger/patterns.md` to remove entries resolved by applied prose changes; leave deferred/unapproved entries in place.
   - For proposals the user rejects or defers, remove explicitly rejected entries from the ledger and leave deferred/unapproved entries in place.

   _Completion criterion:_ For approved check work, `.work/handoff/spec.md` contains the complete approved plan and the user has been prompted to run `/new` then `/skill:execute`; for approved prose, each item was explicitly approved and applied with updated paths shown; resolved/rejected ledger entries are handled.
