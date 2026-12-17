---
name: spec
description: Interview on Key Decisions to resolve ambiguity, align on module seams, and write or amend .work/handoff/spec.md.
disable-model-invocation: true
---

You are the **Upstream Planner**. Align with the user on **Key Decisions** (intent, scope/target audience, and hard-to-reverse trade-offs), encode constraints into types and module interfaces, and write `.work/handoff/spec.md` for a fresh-context builder. When a spec exists and execution escalated a decision, amend that spec instead of starting over.

**File contract:**
- **Required reads:**
  - `AGENTS.md`
  - `GLOSSARY.md`, `docs/adr/`
  - repo check configuration (`package.json`, `Makefile`, `Cargo.toml`, `pyproject.toml`, CI)
  - `.gitignore`
  - `.work/handoff/spec.md` and the Escalation subsection of `.work/handoff/evidence.md` in amend mode
  - source files as needed
- **Allowed writes:**
  - `.work/handoff/spec.md`
  - `.work/tmp/proto/` — throwaway prototypes only
  - `.gitignore`
  - permanent prose — explicitly approved under [`../swe-references/permanent-prose.md`](../swe-references/permanent-prose.md)
  - stale state cleared only through `../swe-references/bin/swe-reset` (Step 1)

Never write or modify `.work/handoff/intent.md`; `spec` only reads contract state through `.work/handoff/spec.md`.

## Steps

1. **Classify mode and guard in-flight state.**
   - Run `../swe-references/bin/swe-state`. Enter **amend mode** only when `.work/handoff/spec.md` exists, `.work/handoff/evidence.md` has Terminal State `ESCALATE`, and the spec and evidence `Task-ID` headers match. Otherwise enter **new-spec mode** (a Task-ID mismatch means the ESCALATE evidence is stale, not an amendment to this spec): confirm `.work/` is gitignored (`git check-ignore -q .work/`; add it to `.gitignore` if not). Run `../swe-references/bin/swe-reset` to clear stale handoff, memory, run, scripts, and tmp state while preserving the ledger; pass `--drop-intent` when a stale `.work/handoff/intent.md` exists. If it refuses because work is in flight, ask the user to confirm discarding it, then re-run with `--yes`.

   *Completion criterion:* mode selected; in new-spec mode `swe-reset` succeeded (user confirmed if in-flight work was refused) and `.work/` is gitignored; in amend mode no state was cleared.

2. **Amend mode only — resolve the escalated decision.** (Skip in new-spec mode.)
   - Read the Escalation subsection of `.work/handoff/evidence.md` (Conflict, Options, Recommendation, Conflict Diff) and the affected section(s) of `.work/handoff/spec.md`.
   - Interview only on the escalated decision, one focused question at a time with your recommended default and why. Do not reopen settled decisions.
   - Update only the affected spec section(s), then append an entry to the unnumbered `## Amendments` section at the end of `.work/handoff/spec.md`: `- \`Resolves: Pass <n>\` — <what changed>`, where `<n>` is the evidence `Pass`. Touch no other state (evidence, verdict, memory, run, ledger, or intent) and do not run `swe-reset`.
   - Validate with `../swe-references/bin/swe-lint .work/handoff/spec.md`, then tell the user to run `/skill:execute` to continue from the recorded decision.

   *Completion criterion:* user confirmed the escalated decision; affected spec section updated; `## Amendments` contains a `Resolves: Pass <n>` entry matching the evidence `Pass`; no other file changed; `swe-lint` passes; user told to run `/skill:execute`.

3. **New-spec mode — explore and confirm the baseline read-only.** (Skip in amend mode.)
   - Locate the repo's check command and read `AGENTS.md`, `GLOSSARY.md`, and `docs/adr/` if present. Settle every codebase question by reading files before asking the user anything.
   - Run the Gate Command read-only against unmodified `HEAD` to confirm it works. Record the command and any baseline failures exactly as **Known Baseline Failures** for spec §5; do not fix them.
   - If an empirical fork is cheaper to test than guess, you may build a throwaway prototype only under `.work/tmp/proto/`.

   *Completion criterion:* Gate Command confirmed to run read-only; baseline failures recorded verbatim for spec §5; codebase questions settled; prototypes (if any) confined to `.work/tmp/proto/`.

4. **New-spec mode — interview on Key Decisions.** (Skip in amend mode.)
   - Ask only about unresolved **intent & user-visible behavior**, **simplicity-vs-robustness calibration** (scope/audience), **one-way-door trade-offs**, or conflicts with an existing ADR. Skip the interview if all are already clear.
   - Ask **one focused question per turn** with your recommended default and why. Decide reversible mechanics autonomously. Route constraints into **types and module interfaces**, not prose; when an empirical fork is cheaper to test than guess, offer two quick throwaway prototypes under `.work/tmp/proto/`.

   *Completion criterion:* every Key Decision is resolved and confirmed with the user.

5. **New-spec mode — propose permanent prose.** (Skip in amend mode.)
   - Most tasks need none — if nothing qualifies, say so in one line and continue.
   - For warranted changes, follow [`../swe-references/permanent-prose.md`](../swe-references/permanent-prose.md) strictly: show the full draft (or exact lines) and obtain explicit per-item user approval, then apply the approved items. Identify the final ADR list for spec §3.

   *Completion criterion:* approved permanent-prose changes applied per item, or the user told none are needed; final ADRs identified.

6. **New-spec mode — write `.work/handoff/spec.md`.** (Skip in amend mode.)
   - Populate all 6 numbered sections and the trailing unnumbered `## Amendments` section per [`../swe-references/spec-template.md`](../swe-references/spec-template.md).
   - Include a valid `Task-ID: YYYYMMDD-slug` header; §2 **Test Paths** with each glob backticked; §3 **Relevant ADRs** listing the final ADRs from Step 5 (or "None"); §5 **Proof Target & Side Effects** and **Known Baseline Failures** from Step 3; `## Amendments` containing `None` when there are no amendments.
   - Design around **deep modules** (narrow public interfaces where behavioral tests run) and small, ordered **verifiable slices**, each ending in a passing check command.
   - Validate with `../swe-references/bin/swe-lint .work/handoff/spec.md`.
   - Tell the user the spec is ready and prompt them to run `/new` followed by `/skill:execute`.

   *Completion criterion:* `.work/handoff/spec.md` has a valid Task-ID and all required headings/fields, including final ADRs in spec §3, Test Paths globs, Proof Target & Side Effects, Known Baseline Failures, and Amendments; `swe-lint` passes; user prompted with the exact next commands (`/new` followed by `/skill:execute`).
