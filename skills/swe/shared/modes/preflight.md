# Preflight, `.work/` Hygiene & Iteration Start

- **When to load:** Before any `.work/` read/write or iteration transition.
- **Parameters:**
  - `gitignore_mode`: `ensure` (add `.work/` to `.gitignore` if missing) | `require` (stop and ask user to add `.work/` to `.gitignore`).
  - `require_iteration`: `none` | `init` (valid init line, `base_ancestor=yes`, `clean=yes`) | `pass` (same as `init`, plus `latest_pass!=none` and `head_is_latest_pass=yes`).
  - `definitions`: resolved `$SKILL/references/definitions.md`.
- **Returns to:** Calling step (or `Stop` on failure).

## Steps

1. Run `$SKILL/scripts/work.sh status` (do **not** parse `.work/run/passes.jsonl` directly).
   - If `work_gitignored=no`:
     - `gitignore_mode: ensure` → add `.work/` to `.gitignore` before any `.work/` write.
     - `gitignore_mode: require` → **stop** and ask the user to add `.work/` to `.gitignore`.
2. Check `require_iteration`:
   - `none`: proceed (if starting a fresh iteration later, use **Starting a New Iteration** below).
   - `init` or `pass`:
     - Require `state` in `{init, pass}` (for `pass`, specifically `state=pass` and `latest_pass!=none`), `base_ancestor=yes`, and (for `pass`) `head_is_latest_pass=yes`. On missing/invalid/squashed/mismatched state, **stop and ask the user**—never infer scope from `HEAD`.
     - Require `clean=yes`. If `clean=no`, inspect `git status --porcelain --untracked-files=normal` and **stop**: ask the user to commit, stash, or discard changes. If any dirty path matches the test layout in `definitions.md`, require discarding/restoring it—committing it is not an accepted remedy.

## Starting a New Iteration (`work.sh init`)

Use when a caller is explicitly about to call `work.sh init` (never call `init` before confirming an open iteration):

1. Check `work.sh status` (and whether `.work/handoff/spec.md` exists). If an open iteration exists (`state` is `init` or `pass`, or `spec.md` exists), **confirm with the user** that discarding its `.work/` state is acceptable (`init` removes every top-level `.work/` entry except `.work/ledger/` and best-effort removes `/tmp/<previous-iteration-id>/`).
2. Run `$SKILL/scripts/work.sh init` once and keep the printed iteration ID for `.work/handoff/spec.md` and `/tmp/<id>/`. (Requires a `HEAD` commit.)
