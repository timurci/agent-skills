---
name: skill-lab
description: Static review, drafting, and refinement for SKILL.md packages.
disable-model-invocation: true
---

# Skill Lab

Static review, drafting, and refinement for `SKILL.md` packages.

## Routing

Accept `evaluate <dir|SKILL.md>` or `develop <spec>`, each accepting optional `tier=high|mid|low` (asked once if omitted, with `mid` as the default). Resolve `<skill-lab>` to the absolute directory containing this `SKILL.md`. If `<dir>` points directly to a `SKILL.md` file, normalize `<dir>` to its parent directory. Create one fresh `<scratch>` directory per run for run artifacts in a host scratch or temp directory outside the target repository (and outside `<dir>` when evaluating), and reuse it for the run.

Require an explicit `evaluate` or `develop` mode keyword; never infer a mode. Reject invalid `tier=` values (anything outside `high`, `mid`, `low`). When mode, required argument, or `tier=` is missing, invalid, or ambiguous, ask **once**—present `mid` as the default tier (when mode is `develop`, read `<skill-lab>/references/develop-guide.md` before asking). Use `mid` if the user accepts the default. If the reply is still incomplete or invalid, stop and report exactly what is unresolved.

## Evaluate mode

When mode is `evaluate`, read `<skill-lab>/references/evaluate-guide.md` and follow it.

## Develop mode

When mode is `develop`, read `<skill-lab>/references/develop-guide.md` and follow it.
