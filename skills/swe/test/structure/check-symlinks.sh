#!/usr/bin/env bash
# Verifies the in-repo symlink manifest: every expected symlink exists with
# the exact target and resolves, and no unexpected symlinks remain under the
# five skill directories.
set -euo pipefail

script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
cd "$script_dir"

# Exact symlink manifest: "<skill>/<dest_rel> <target_rel_from_dest_dir>"
MANIFEST=(
  # plan
  "plan/references/definitions.md ../../shared/policy/definitions.md"
  "plan/references/permanent-prose.md ../../shared/policy/permanent-prose.md"
  "plan/references/spec-template.md ../../shared/contracts/spec-template.md"
  "plan/references/memory-template.md ../../shared/contracts/memory-template.md"
  "plan/modes/preflight.md ../../shared/modes/preflight.md"
  "plan/modes/apply-prose-or-spec.md ../../shared/modes/apply-prose-or-spec.md"
  "plan/scripts/work.sh ../../shared/scripts/work.sh"

  # execute
  "execute/references/definitions.md ../../shared/policy/definitions.md"
  "execute/references/spec-template.md ../../shared/contracts/spec-template.md"
  "execute/references/evidence-template.md ../../shared/contracts/evidence-template.md"
  "execute/references/verdict-template.md ../../shared/contracts/verdict-template.md"
  "execute/modes/preflight.md ../../shared/modes/preflight.md"
  "execute/scripts/work.sh ../../shared/scripts/work.sh"

  # verify
  "verify/references/definitions.md ../../shared/policy/definitions.md"
  "verify/references/spec-template.md ../../shared/contracts/spec-template.md"
  "verify/references/evidence-template.md ../../shared/contracts/evidence-template.md"
  "verify/references/verdict-template.md ../../shared/contracts/verdict-template.md"
  "verify/references/patterns-template.md ../../shared/contracts/patterns-template.md"
  "verify/modes/preflight.md ../../shared/modes/preflight.md"
  "verify/scripts/work.sh ../../shared/scripts/work.sh"

  # harden
  "harden/references/definitions.md ../../shared/policy/definitions.md"
  "harden/references/permanent-prose.md ../../shared/policy/permanent-prose.md"
  "harden/references/spec-template.md ../../shared/contracts/spec-template.md"
  "harden/references/patterns-template.md ../../shared/contracts/patterns-template.md"
  "harden/modes/preflight.md ../../shared/modes/preflight.md"
  "harden/modes/apply-prose-or-spec.md ../../shared/modes/apply-prose-or-spec.md"
  "harden/scripts/work.sh ../../shared/scripts/work.sh"

  # audit
  "audit/references/definitions.md ../../shared/policy/definitions.md"
  "audit/references/permanent-prose.md ../../shared/policy/permanent-prose.md"
  "audit/references/spec-template.md ../../shared/contracts/spec-template.md"
  "audit/modes/preflight.md ../../shared/modes/preflight.md"
  "audit/modes/apply-prose-or-spec.md ../../shared/modes/apply-prose-or-spec.md"
  "audit/scripts/work.sh ../../shared/scripts/work.sh"
)

SKILLS=(plan execute verify harden audit)

is_expected_link() {
  local rel=$1 entry dest
  for entry in "${MANIFEST[@]}"; do
    dest=${entry%% *}
    if [ "$dest" = "$rel" ]; then
      return 0
    fi
  done
  return 1
}

errors=0

# 1. Verify expected symlinks point to exact targets and resolve
for entry in "${MANIFEST[@]}"; do
  dest=${entry%% *}
  target=${entry#* }
  if [ ! -L "$dest" ]; then
    printf 'FAIL: missing symlink %s\n' "$dest" >&2
    errors=$((errors + 1))
    continue
  fi
  actual=$(readlink "$dest")
  if [ "$actual" != "$target" ]; then
    printf 'FAIL: symlink %s points to %s, expected %s\n' "$dest" "$actual" "$target" >&2
    errors=$((errors + 1))
    continue
  fi
  if [ ! -e "$dest" ]; then
    printf 'FAIL: dangling symlink %s -> %s\n' "$dest" "$target" >&2
    errors=$((errors + 1))
  fi
done

# 2. Verify no unexpected symlinks remain under skill dirs
for skill in "${SKILLS[@]}"; do
  [ -d "$skill" ] || continue
  while IFS= read -r -d '' link; do
    rel=${link#./}
    if ! is_expected_link "$rel"; then
      printf 'FAIL: unexpected symlink %s (not in MANIFEST)\n' "$rel" >&2
      errors=$((errors + 1))
    fi
  done < <(find "./$skill" -type l -print0)
done

if [ "$errors" -gt 0 ]; then
  printf 'check-symlinks.sh: %d check(s) failed\n' "$errors" >&2
  exit 1
fi

printf 'OK: %d symlinks verified (exact targets, none dangling, no unexpected symlinks)\n' "${#MANIFEST[@]}"
