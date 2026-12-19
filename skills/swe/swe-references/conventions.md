# Shared Conventions

**Paths:** `$SKILL` = the directory of the invoking skill as loaded (e.g. `~/.agents/skills/swe/execute`); `$SKILL/...` paths are relative to it, all other paths are relative to the repo root (cwd).

Operational rules shared by all `swe` skills — stated here once; skills point here instead of restating them. Artifact schemas live in the templates; permanent-prose policy lives in `$SKILL/../swe-references/permanent-prose.md`.

- **Transient `.work/`:** `.work/` is gitignored run state bridging phases within an iteration (plus the persistent `.work/ledger/` backlog), never permanent repository truth. Confirm `.work/` is gitignored (`git check-ignore -q .work/`) before creating run state: skills that author handoffs (`spec`, `harden`, `audit`) add it to `.gitignore` if missing; `execute` and `verify` instead stop and ask the user to add it.
- **Temporary files:** put scratch files under `.work/tmp/` or `/tmp/<iteration-id>/`, using the iteration ID from `$SKILL/../swe-references/work.sh iteration-id` when one is recorded (also recorded in the `.work/handoff/spec.md` header; otherwise `.work/tmp/` only), and remove them before returning. Exceptions a skill states explicitly (e.g. retained proof scripts under `.work/scripts/`, run state under `.work/run/`) are not scratch.
- **Check command & full gate:** locate the repo's check configuration (`package.json`, `Makefile`, `Cargo.toml`, `pyproject.toml`, CI). The full gate is `typecheck`, `lint`, `test` — assembled ad hoc if no single command exists.
- **Fresh-context handoffs:** every phase boundary prompts `/new` before the next skill runs — including `execute`→`verify` and `verify`→`execute`; each skill names its specific next skill and exit state.
