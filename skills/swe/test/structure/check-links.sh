#!/usr/bin/env bash
# Checks in-repo skill links: $SKILL/... references resolve inside their skill
# (with no direct ../shared/ references) and worker prompts stay isolated from
# $SKILL and work.sh.
set -euo pipefail

script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
cd "$script_dir"

SKILLS=(plan execute verify harden audit)

errors=0

# 1. Verify every $SKILL/... and <resolved $SKILL>/... reference resolves inside that skill
#    (Follow symlinks so shared/modes/*.md referenced by a skill are checked inside that skill too.)
for skill in "${SKILLS[@]}"; do
  while IFS= read -r -d '' md; do
    while IFS= read -r ref; do
      [ -n "$ref" ] || continue
      rel_path=${ref#*\$SKILL/}
      rel_path=${rel_path#*\$SKILL>/}
      case "$rel_path" in
        *\<*|*\>*) continue ;;
      esac
      if [ ! -e "$skill/$rel_path" ]; then
        printf 'FAIL: unresolved reference %s in %s (missing %s/%s)\n' "$ref" "$md" "$skill" "$rel_path" >&2
        errors=$((errors + 1))
      fi
    done < <(grep -oE '(\$SKILL>|\$SKILL)/[A-Za-z0-9_./<>-]+' "$md" 2>/dev/null | sed -E 's/[.,:;)]+$//' | sort -u || true)
    if grep -q '\.\./shared/' "$md"; then
      printf 'FAIL: direct ../shared/ reference in %s (use $SKILL/... instead)\n' "$md" >&2
      errors=$((errors + 1))
    fi
  done < <(find -L "$skill" -type f -name '*.md' -print0)
done

# 2. Verify worker prompts stay isolated from $SKILL and work.sh
for skill in "${SKILLS[@]}"; do
  [ -d "$skill/agents" ] || continue
  while IFS= read -r -d '' ag; do
    if grep -qE '\$SKILL|work\.sh' "$ag"; then
      printf 'FAIL: worker prompt %s references $SKILL or work.sh (pass resolved paths from orchestrator)\n' "$ag" >&2
      errors=$((errors + 1))
    fi
  done < <(find "$skill/agents" -type f -name '*.md' -print0)
done

if [ "$errors" -gt 0 ]; then
  printf 'check-links.sh: %d check(s) failed\n' "$errors" >&2
  exit 1
fi

printf 'OK: all $SKILL/ references resolve (incl. transitive links), no direct ../shared/ references, worker prompts isolated\n'
