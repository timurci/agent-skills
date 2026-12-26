# Skill Lab Contracts

Shared contracts for every lens. Definitions live in [GLOSSARY.md](GLOSSARY.md).

## Routing rule

Boundaries between lenses are claim types, not scan territory. Lenses may read the same files and quote the same lines, but each files only the claim type its lens owns; no mid-pass handoffs. A duplicated pair may yield an L1 null-effect pruning claim when one copy can be removed without changing behavior; if the copies conflict, L4 owns the conflict claim and L1 must not decide which copy wins. When the same edit could be framed as either context-tax pruning or clarity calibration, L1 owns edits that leave agent behavior unchanged and L3 owns wording changes that affect clarity, steering, or explicitness. For a frontmatter description when `model_invoked=yes`, L1 owns bloat and duplication and L3 owns trigger precision. Overlapping findings on the same text are joined at synthesis.

| Claim type | Owning lens |
|---|---|
| Null-effect pruning (removing, collapsing, or compacting instructions, rules, sections, or duplicate/near-copy text; including standard-knowledge explanations), stale rules, lazy-loading conditional rules/procedures into references or script checks/commands, at-rest description bloat when `model_invoked=yes` | L1 context tax |
| Task breadth, branching depth, procedure decomposition, script extraction only when explicitly requested for identical behavior or needed to relieve high cognitive load, missing script call contracts (arguments, outputs the caller needs, exit codes; documented in the skill or script usage/help) | L2 cognitive load |
| Ambiguous wording, directive strength, available leading words, `target_tier` calibration, single-run overfitting, pointer wording, description precision when `model_invoked=yes` (otherwise slash-command name clarity only) | L3 clarity and pointers |
| Rule conflicts (rule-vs-rule, rule-vs-example, external conflicts with both sides cited), drifting near-copy conflicts, unreachable branches, weak or missing completion criteria, scripts violating contracts (swallowed errors, unguarded destructive operations, documented behavior mismatch) | L4 integrity and verification |

## Finding format

Each finding is one list item with nested fields:

```markdown
- [L<N>][SEV: high|med|low] <file>:<lines> — <label>
  - Quote: "<verbatim flagged span>" [ | "<second verbatim span>" ]
  - Claim: <one sentence; L1: the concrete null-effect hypothesis; L4: name the counterpart and its anchor>
  - Fix: <specific edit, extraction, or structural move>
  - Confidence: high | med | verify-by-run
```

- `Quote` is verbatim target text. For a pair claim (duplicate pair or contradiction pair), list both spans in location order separated by ` | ` and both anchors in `<file>:<lines>`; check every span verbatim against the target.
- For a `verify-by-run` finding, add `- Probe: <task that exercises the quoted span>` and `- Delta: <named observable output or step difference that proves the span load-bearing>` after `Confidence`; the probe protocol below defines the runs and evidence log.

### Merge and join

- **Merge key:** `file` + whitespace-normalized `Quote`; line numbers are informational and may drift after edits.
- **Synthesis join:** merge exact-key matches first, then group findings whose quoted spans overlap or contain one another in the same file so related claims on the same text (for example L1 context-tax and L4 conflict claims) appear together. Merged severity takes the maximum; keep every lens tag and every fix.

## Probe protocol

- Every `verify-by-run` finding carries its disputed `Quote`, a probe task that exercises that text, and a named observable delta: the output or step difference that would prove the text load-bearing.
- Run the probe at least three times before and at least three times after the proposed edit. For a pruning or compact-rewrite edit, any before/after run showing the named delta means the removed or changed text is load-bearing: keep it. If no run shows the delta, accept the edit and note residual uncertainty. Apply the same before/after delta rule to reject any edit that changes behavior unexpectedly.
- Log the probe task, the three or more before runs, the three or more after runs, and the observed delta in a short evidence file under the scratch directory outside the target, and report that file's path. The run is the record, not the argument.
