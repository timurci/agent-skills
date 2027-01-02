# Synthesis and Report Contract

Orchestrator only. Run in Evaluate Step 3 over `<scratch>/manifest.md` and `<scratch>/raw/L1.md`–`L5.md`. Do not load into lens workers.

## 1. Validate raw atomic findings (before any grouping)

Keep every raw finding atomic with its original `ID`.

Turn each manifest mechanical defect (malformed/missing frontmatter, non-boolean `disable-model-invocation`, `name` vs. directory mismatch, missing `description`, broken relative file/section links, orphan runtime files) into an atomic `M-<seq>` finding with `Evidence: verified-static`, `Change: behavior-changing` (for orphan runtime files, use `claimed-preserving` when proposing removal of an unused file, or `behavior-changing` when wiring it in via a pointer), `SEV` from the tag rubric by impact (`high` when loadability or a required reference breaks; `med` for `name`/`description`/link defects; `low` for orphan runtime files), `Anchors` to the affected path and lines, `Claim` naming the defect, and `Fix` giving the concrete repair.

Verify each worker finding's ownership by **proposed operation** (never by unknowable future runtime outcome):

| Lens | Owns proposed operation |
|---|---|
| `M` (manifest) | Frontmatter syntax/`name`/boolean errors, missing `description`, broken file/section links, orphan runtime files |
| `L1` | Pruning/compacting existing text, non-conflicting duplicate removal, stale rules, lazy-loading conditional blocks (`placement` + trigger pointer), redundant `description` wording when `model_invoked=yes` |
| `L2` | Task breadth/scope changes, branching flattening, sequence splits, script extraction, script call contracts & runnability prerequisites |
| `L3` | Ambiguous modifiers, directive force, steering leading words, tier explicitness calibration (`high`/`mid`/`low`), incidental overfitting, pointer wording, description trigger precision (`model_invoked=yes`) or human-facing summary (`model_invoked=no`) |
| `L4` | Internal/external/near-copy conflicts (after ruling out overrides), mechanically dead branches, step exit gates & skill-level deliverable contract, script/inline-shell safety & doc-vs-code mismatches, `disable-model-invocation` consistency |
| `L5` | Imperative mood/direct address, positive framing vs. negation, active voice/prose mechanics, instruction voice vs. output persona, terminology/register consistency |

- **Reassign** misfiled valid claims to the owning lens and record the original ID and new owner for triage. Do not drop a real defect solely because the wrong lens reported it.
- **Drop** only provably invalid claims (non-verbatim quote, refuted by an override/precedence rule, duplicate of a manifest defect, or outside scope/disallowed file). Record the drop count and a 1-line reason per dropped ID.

## 2. Adjudicate into Edit Units

Group validated atomic findings targeting the same file region (or one cohesive cross-file move/contract) into **edit units** (`U1`, `U2`, ...). Never union mutually exclusive fixes into one edit.

```markdown
- U<seq> [<Phase>][SEV: high|med|low][<Change>][<Evidence>] <target path(s)>
  - Sources: <M-xx, L1-xx, ...>
  - Fix: <one concrete chosen edit (old/new summary) or move destination + exact trigger pointer wording>
  - Alternatives (not applied): <competing proposals + 1-line trade-off, if any>
  - Depends on / Conflicts with: <U-ids, if any>
  - Check-note: <carried verbatim when Evidence is needs-runtime-check>
```

Rules:
- **Same-span precedence:** when findings compete on the same text, pick the winner in fixed order:
  1. Integrity, fail-closed safety, mechanical validity (`M` / `L4`)
  2. Scope changes (`L2` task add/remove — flag for explicit user decision)
  3. Delete / move / keep disposition (`L1` pruning or lazy-load, `L2` decomposition or script)
  4. Pointer, wording, and style calibration on **surviving** text (`L3` / `L5`)
- **Conservative rollup:** `SEV` takes the highest valid impact of included items; if a claimed-preserving cut depends on any `needs-runtime-check` item, keep `Evidence: needs-runtime-check`.

## 3. Sort order

Map each edit unit to exactly one phase bucket, then sort by bucket → `SEV` descending (`high` → `med` → `low`) → `SKILL.md` before secondary files → `U<seq>`:

1. **`P1-integrity-safety`** — frontmatter/broken links, conflicts, destructive shell/script bugs, fail-closed gaps, deliverable/exit-gate defects.
2. **`P2-scope-structure`** — task add/remove (`scope-changing`), branching/sequence splits, script offload, lazy-loading moves, orphan cleanup.
3. **`P3-contracts-clarity`** — script runnability contracts, pointer wording, description edits, directive/ambiguity/overfitting/tier edits, style/tone wording.
4. **`P4-pruning`** — null-effect pruning, stale rules, non-conflicting duplicate removal, compaction.

When presenting edits, note that line numbers can drift after earlier edits—locate surviving edits by quoted text/context, and inspect moved blocks for local redundancy only after relocation.

## 4. Report template (`<scratch>/report.md`)

1. **Header:** target `<dir>`, mode, `target_tier`, `model_invoked`, workspace instruction allowlist, and lens terminal status (`L1..L5: ok | error | missing`).
2. **Triage summary:** raw finding count, reassigned count (with `original ID -> owner`), dropped count (with 1-line reasons), and edit-unit count by phase.
3. **Edit units** (`P1` → `P4`). State explicitly when any proposed split adds new always-loaded descriptions.
4. **Could Not Verify** — failed/missing lenses, present-but-unreadable normative files, and excluded special/oversized/binary/maintainer-note files.
5. **Needs Runtime Check** — index of `needs-runtime-check` unit IDs + `Check-note`s (keep by default until verified in a real environment with chosen model(s) and provider(s)).
6. **Artifacts** — exact paths to `<scratch>/manifest.md`, each written `<scratch>/raw/L<N>.md` (noting any missing file for failed/missing lenses), and `<scratch>/report.md`.
