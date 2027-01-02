---
name: skill-lab
description: Use when developing or evaluating a SKILL.md package.
disable-model-invocation: true
---

# Skill Lab

Static review, drafting, and refinement for `SKILL.md` packages.

## Routing

Accept `evaluate <dir|SKILL.md>` or `develop <spec>`, each accepting optional `tier=high|mid|low` (asked once if omitted, with `mid` as the default). Resolve `<skill-lab>` to the absolute directory containing this `SKILL.md`. If `<dir>` points directly to a `SKILL.md` file, normalize `<dir>` to its parent directory. Create one `<scratch>` directory per run outside the active target (`<dir>` for Evaluate, `<draft-dir>` for Develop) and reuse it for the run's artifacts.

Never infer a mode. Reject invalid `tier=` values (anything outside `high`, `mid`, `low`). When mode, required argument, or `tier=` is missing, invalid, or ambiguous, ask **once**—present `mid` as the default tier and, for `develop`, include any missing parameter from `references/develop-guide.md` in that same question so the user is never prompted twice. Use `mid` if the user accepts the default. If the reply is still incomplete or invalid, stop and report exactly what is unresolved.

## Evaluate mode

Strictly read-only on `<dir>` and all external files; writes only to `<scratch>`. Read `<skill-lab>/references/evaluate-guide.md` and follow its three steps.

## Develop mode

May create and edit files only inside the approved `<draft-dir>`. Read `<skill-lab>/references/develop-guide.md` and follow its three steps; the guide holds the develop-specific handoff and refinement rules.
