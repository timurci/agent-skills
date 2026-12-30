#!/usr/bin/env bash
# Creates/refreshes relative symlinks inside skills/swe/<skill>/ pointing to shared/
# and verifies (--check) that no symlink is dangling and every $SKILL/... reference resolves.
set -euo pipefail

script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
cd "$script_dir"

check_only=0
if [ "${1:-}" = "--check" ]; then
  check_only=1
elif [ $# -gt 0 ]; then
  printf 'usage: setup-symlinks.sh [--check]\n' >&2
  exit 1
fi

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

if [ "$check_only" -eq 0 ]; then
  for entry in "${MANIFEST[@]}"; do
    dest=${entry%% *}
    target=${entry#* }
    mkdir -p "$(dirname "$dest")"
    ln -sfn "$target" "$dest"
  done

  for skill in "${SKILLS[@]}"; do
    while IFS= read -r -d '' link; do
      rel=${link#./}
      if ! is_expected_link "$rel"; then
        rm -f "$link"
        printf 'removed stale symlink: %s\n' "$rel"
      fi
    done < <(find "./$skill" -type l -print0)
  done
  chmod +x shared/scripts/work.sh setup-symlinks.sh
fi

# 1. Verify expected symlinks point to exact targets and resolve
for entry in "${MANIFEST[@]}"; do
  dest=${entry%% *}
  target=${entry#* }
  if [ ! -L "$dest" ]; then
    printf 'FAIL: missing symlink %s (run: ./setup-symlinks.sh)\n' "$dest" >&2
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
  while IFS= read -r -d '' link; do
    rel=${link#./}
    if ! is_expected_link "$rel"; then
      printf 'FAIL: unexpected symlink %s (not in MANIFEST)\n' "$rel" >&2
      errors=$((errors + 1))
    fi
  done < <(find "./$skill" -type l -print0)
done

# 3. Verify every $SKILL/... and <resolved $SKILL>/... reference resolves inside that skill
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

# 4. Verify worker prompts stay isolated from $SKILL and work.sh
for skill in "${SKILLS[@]}"; do
  [ -d "$skill/agents" ] || continue
  while IFS= read -r -d '' ag; do
    if grep -qE '\$SKILL|work\.sh' "$ag"; then
      printf 'FAIL: worker prompt %s references $SKILL or work.sh (pass resolved paths from orchestrator)\n' "$ag" >&2
      errors=$((errors + 1))
    fi
  done < <(find "$skill/agents" -type f -name '*.md' -print0)
done

# 5. Verify shell script syntax
if ! bash -n shared/scripts/work.sh; then
  printf 'FAIL: syntax error in shared/scripts/work.sh\n' >&2
  errors=$((errors + 1))
fi
if ! bash -n setup-symlinks.sh; then
  printf 'FAIL: syntax error in setup-symlinks.sh\n' >&2
  errors=$((errors + 1))
fi

if [ "$errors" -gt 0 ]; then
  printf 'setup-symlinks.sh: %d check(s) failed\n' "$errors" >&2
  exit 1
fi

printf 'OK: %d symlinks verified, all $SKILL/ references resolve (incl. transitive links), worker prompts isolated, shell syntax OK\n' "${#MANIFEST[@]}"
