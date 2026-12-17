#!/bin/sh
# Run all SWE reference tests and the documentation self-check.

set -u

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)

if repo_root=$(git -C "$script_dir" rev-parse --show-toplevel 2>/dev/null) && [ -n "$repo_root" ]; then
  :
else
  repo_root=$(CDPATH= cd -- "$script_dir/../../../../.." && pwd)
fi

cd "$repo_root" || {
  echo "run-all: cannot cd to repo root: $repo_root" >&2
  exit 1
}

passed=0
failed=0
total=0
failed_name=""

run_one() {
  script=$1
  base=${script##*/}
  total=$((total + 1))
  printf 'RUN  %s\n' "$base"
  if "$script"; then
    passed=$((passed + 1))
    printf 'PASS %s\n' "$base"
    return 0
  fi
  failed=$((failed + 1))
  failed_name=$base
  printf 'FAIL %s\n' "$base" >&2
  return 1
}

for f in "$script_dir"/test-swe-*.sh; do
  [ -f "$f" ] || continue
  base=${f##*/}
  [ "$base" = "test-lib.sh" ] && continue
  [ "$base" = "run-all.sh" ] && continue
  if ! run_one "$f"; then
    break
  fi
done

if [ "$failed" -eq 0 ]; then
  selfcheck="$script_dir/test-suite-selfcheck.sh"
  if [ ! -f "$selfcheck" ]; then
    total=$((total + 1))
    failed=$((failed + 1))
    failed_name=${selfcheck##*/}
    printf 'FAIL missing %s\n' "${selfcheck##*/}" >&2
  else
    if ! run_one "$selfcheck"; then
      :
    fi
  fi
fi

if [ "$failed" -ne 0 ]; then
  printf 'SUMMARY: FAIL (%s passed, %s failed, stopped at %s)\n' "$passed" "$failed" "$failed_name" >&2
  exit 1
fi

printf 'SUMMARY: PASS (%s passed, 0 failed)\n' "$passed"
exit 0
