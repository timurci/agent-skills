# ADRs and other permanent prose

This is the authoritative policy for permanent prose: ownership, approval, content, ADR eligibility and format, and audit criteria. [`../../PRINCIPLES.md`](../../PRINCIPLES.md) supplies the rationale for keeping prose minimal.

The default is **no ADR**. Most tasks produce zero. An ADR is permanent context: future agents read it as law and it cannot be quietly removed, so the only question is whether the context is genuinely needed.

## When an ADR is warranted

All of these must hold:

1. **Scope** — architectural (module boundaries, dependency direction, data flow, state or persistence format, public contracts), or methodological in scientific code (numerical scheme, estimator, validation or calibration strategy, data-handling convention, units/precision, reproducibility).
2. **Trigger** — a future agent with fresh context could plausibly reconsider the choice: it looks wrong or counter-intuitive, or the alternatives look equally acceptable.
3. **Content** — it answers *"we weighed the options; here's why X and not Y"*, never just *"we're doing X here"*. The reason is durable (still true for a different task a year from now), names consequences rather than preferences, and would change what a future agent does.
4. **Why, not what** — it does not restate a rule that the code, types, tests, or a check script already enforce. It may still be warranted for *why* an enforced design exists, because a type or a lint message can say what is banned but not why.
5. **The why comes from the conversation** — the rationale is extracted from what was actually discussed and agreed during planning. Do not justify a decision on your own, and do not invent a plausible-sounding reason. If the rationale for rejecting the intuitive alternative has not been stated, ask.

Whether a decision clears this bar is your judgement as the planner. It becomes a permanent record only when the user approves it.

Corollaries — not an ADR:

- A local, easily reversible choice.
- Something the code, a type, a test, or a check already makes obvious.
- A temporary constraint ("no time", "not needed yet") — that is a TODO, not a record.
- A restatement of an existing record — change that record instead, with approval.

## Ownership and approval

`spec` is the only writer of `docs/adr/`, `AGENTS.md`, and `GLOSSARY.md`. `execute`, `verify`, `harden`, and `audit` consume these files and report needed changes; `spec` writes them.

- Flag candidates in one line as they come up during planning; do not draft yet.
- At the end, alongside the spec, show the **full draft text** of each candidate.
- Each record needs **its own explicit yes**. Approval of the spec or of another record does not carry over; never bundle records; silence is not approval.
- Write only the approved records, then show the user the final path and text.

Before showing a draft, check all five:

- A future agent would recognise the alternative as their own first instinct, not a strawman.
- "Why we don't" names a consequence, not a preference.
- Nothing in it restates what the code, types, tests, or checks already enforce.
- Every claim is traceable to something said in the planning conversation.
- It would change what a future agent does.

`AGENTS.md` and `GLOSSARY.md` follow the same approval rule:

- **`AGENTS.md` (<100 lines):** project calibration (intent, scope, target audience) plus a navigation map (check command and top-level layout).
- **`GLOSSARY.md`:** divergent domain vocabulary where project-specific concepts differ from standard software terms — define the concept without banning acceptable synonyms unless the user explicitly restricts them.

## Format

One file per decision, `docs/adr/NNNN-slug.md`, using the next unused number. Keep it short. No title heading, no date.

```markdown
**Governs:** <paths, modules, or commands this constrains>

<Context: 2–4 sentences on what was true when we decided — the constraints and requirements that shaped the choice, as discussed in planning.>

<Why X and not Y: the alternative(s) a fresh agent would reach for, and the durable reason we don't, with the consequence of adopting them.>

**Reconsider when:** <the observable condition that would flip this.>
```

## Changing an existing decision

Records are kept current, not historical. When a decision changes, **replace the record's content in place** and keep no old decisions — the file always describes the current choice and its reason. Like any other change to permanent prose, this needs explicit approval.

## Auditing permanent prose

For `AGENTS.md`, check that the check command and navigation map still match the repository. For `GLOSSARY.md`, check that every defined term is still used and no definition contradicts current usage. Account for each as healthy or needing action.

## Does an existing ADR still earn its keep?

Used by `/skill:audit`. For each record:

1. **Still matches the code** — the record describes something that exists.
2. **Trigger still real** — a future agent could still plausibly reconsider the choice.
3. **Why still durable** — the constraint or trade-off behind it still holds.
4. **Still why, not what** — it does not restate what types, tests, or checks now enforce, and the reason is not now visible in a remediation message.
5. **Still changes what an agent does** — a future agent reading it would act differently.

Report a verdict of **keep / rewrite / delete** with one line of why, and flag any two records that contradict each other. Report proposed rewrites and deletions; `spec` writes approved changes.
