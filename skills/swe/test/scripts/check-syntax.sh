#!/usr/bin/env bash
# Checks shell syntax of every real shell script under skills/swe.
# Symlinks are excluded so shared scripts are not checked multiple times.
set -euo pipefail

script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
cd "$script_dir"

errors=0
count=0

while IFS= read -r -d '' script; do
  count=$((count + 1))
  if ! bash -n "$script"; then
    printf 'FAIL: syntax error in %s\n' "$script" >&2
    errors=$((errors + 1))
  fi
done < <(find . -type f -name '*.sh' -print0)

if [ "$errors" -gt 0 ]; then
  printf 'check-syntax.sh: %d check(s) failed\n' "$errors" >&2
  exit 1
fi

printf 'OK: %d shell script(s) passed bash -n\n' "$count"
