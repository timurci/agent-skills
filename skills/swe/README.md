# Software Engineering Skills (`swe`)

A five-skill software factory built around strict separation of context, roles, and information layers.

- **Daily loop:** `plan → execute → verify` (with `/new` fresh-context boundaries via `.work/`).
- **Periodic maintenance:** `harden` (new linters/structural checks & permanent prose) and `audit` (architecture weeds, stale prose, and broken/stiff guardrails).

## Suite layout

```text
skills/swe/
  PRINCIPLES.md          # Philosophy and design rationale (humans/maintainers)
  WRITING.md             # Authoring rules, 5-layer model, anti-pattern catalog
  ONBOARDING.md          # Navigation map: .work/ ownership, skill table, graph
  setup-symlinks.sh      # Interactive installer: links five skills into ~/.agents/skills
  test/
    run.sh               # Test runner (discovers check-*.sh under subfolders)
    structure/           # Skill wiring: symlink manifest, $SKILL/ refs, prompt isolation
    scripts/             # Shell scripts: bash -n syntax, work.sh status behavior
  shared/
    policy/              # Layer 1: static, skill-agnostic definitions & prose policy
    contracts/           # Layer 2: pure artifact schemas (no workflow algorithms)
    modes/               # Layer 4 (shared): parameterized conditional sub-flows
    scripts/work.sh      # Deterministic .work/run & git state helper
  <skill>/
    SKILL.md             # Layer 3: concise orchestrator spine + dispatch cards
    modes/               # Layer 4 (local): triggered branches (+ symlinks to shared/modes/)
    agents/              # Layer 5: black-box subagent prompt files (read only by worker)
    references/          # Symlinks to shared/policy/ & shared/contracts/ needed by this skill
    scripts/             # Symlink to shared/scripts/work.sh
```

## Documentation

- [`ONBOARDING.md`](ONBOARDING.md) — workflow graph, `.work/` artifact ownership, and setup.
- [`PRINCIPLES.md`](PRINCIPLES.md) — core philosophy, Inverted Trust Pyramid, and isolation model.
- [`WRITING.md`](WRITING.md) — normative authoring rules and anti-pattern catalog for maintaining this suite.
