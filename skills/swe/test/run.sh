#!/usr/bin/env bash
# Runs all check-*.sh test modules in this directory and reports an aggregate
# summary. All modules run even when some fail.
set -euo pipefail

script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
cd "$script_dir"

modules=()
while IFS= read -r module; do
  [ -n "$module" ] || continue
  modules+=("$module")
done < <(find . -maxdepth 1 -type f -name 'check-*.sh' -print | LC_ALL=C sort)

if [ "${#modules[@]}" -eq 0 ]; then
  printf 'FAIL: no check-*.sh modules found in %s\n' "$script_dir" >&2
  exit 1
fi

passed=0
failed=0
failed_names=()

for module in "${modules[@]}"; do
  name=${module#./}
  printf '=== %s ===\n' "$name"
  if "$module"; then
    passed=$((passed + 1))
  else
    printf '--- FAILED: %s ---\n' "$name" >&2
    failed=$((failed + 1))
    failed_names+=("$name")
  fi
done

printf '\n'
if [ "$failed" -gt 0 ]; then
  printf 'run.sh: %d passed, %d failed (failed: %s)\n' "$passed" "$failed" "${failed_names[*]}" >&2
  exit 1
fi

printf 'run.sh: all %d module(s) passed\n' "$passed"
