#!/usr/bin/env bash
# Regression tests for shared/scripts/work.sh status output and
# passes.jsonl validation against temporary git repositories.
set -euo pipefail

swe_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
work="$swe_dir/shared/scripts/work.sh"

repo_dir=$(mktemp -d)
backup_dir=$(mktemp -d)
cleanup() {
  rm -rf "$repo_dir" "$backup_dir"
}
trap cleanup EXIT

cd "$repo_dir"
git init -q
git config user.email test@example.com
git config user.name test
echo a > a
git add a
git commit -qm init

errors=0
cases=0

assert_fields() {
  local label=$1
  shift
  local out kv key expected actual failed=0
  cases=$((cases + 1))
  out=$("$work" status)
  for kv in "$@"; do
    key=${kv%%=*}
    expected=${kv#*=}
    actual=$(printf '%s\n' "$out" | sed -n "s/^${key}=//p")
    if [ "$actual" != "$expected" ]; then
      printf 'FAIL [%s]: expected %s=%s, got %s=%s\n' "$label" "$key" "$expected" "$key" "${actual:-<missing>}" >&2
      failed=1
    fi
  done
  if [ "$failed" -ne 0 ]; then
    printf '--- full output [%s] ---\n%s\n---\n' "$label" "$out" >&2
    errors=$((errors + 1))
  fi
}

# 1. No .gitignore and no passes.jsonl
assert_fields "no .gitignore, no passes.jsonl" \
  state=none work_gitignored=no clean=yes

# 2. .work/ ignored before directory exists
printf '.work/\n' > .gitignore
git add .gitignore
git commit -qm gitignore
assert_fields ".work/ ignored before created" \
  state=none work_gitignored=yes clean=yes

# 3. After init
"$work" init >/dev/null
assert_fields "after init" \
  state=init work_gitignored=yes clean=yes base_ancestor=yes latest_pass=none head_is_latest_pass=n/a

# 4. /.work (without trailing slash)
printf '/.work\n' > .gitignore
git add .gitignore
git commit -qm gitignore-noslash
assert_fields "/.work without trailing slash" \
  state=init work_gitignored=yes clean=yes

# 5. Valid pass
echo b > b
git add b
git commit -qm pass1
"$work" record >/dev/null
assert_fields "valid pass" \
  state=pass work_gitignored=yes clean=yes latest_pass=pass:1 head_is_latest_pass=yes

cp .work/run/passes.jsonl "$backup_dir/good_pass.jsonl"

# 6. Valid pass without trailing newline
cp "$backup_dir/good_pass.jsonl" "$backup_dir/no_nl.jsonl"
truncate -s -1 "$backup_dir/no_nl.jsonl"
cp "$backup_dir/no_nl.jsonl" .work/run/passes.jsonl
assert_fields "valid pass without trailing newline" \
  state=pass latest_pass=pass:1

# 7. Invalid first line (missing init type)
printf '{"v":1,"type":"pass","n":1,"commit":"abc","tree":"def"}\n' > .work/run/passes.jsonl
assert_fields "invalid first line" state=invalid

# 8. Corrupt trailing line after valid pass
cp "$backup_dir/good_pass.jsonl" .work/run/passes.jsonl
printf '{"v":1,"type":"bogus"}\n' >> .work/run/passes.jsonl
assert_fields "bogus trailing line" state=invalid

# 9. Duplicate init line
cp "$backup_dir/good_pass.jsonl" .work/run/passes.jsonl
head -n 1 "$backup_dir/good_pass.jsonl" >> .work/run/passes.jsonl
assert_fields "duplicate init line" state=invalid

# 10. Blank middle line
head -n 1 "$backup_dir/good_pass.jsonl" > .work/run/passes.jsonl
printf '\n' >> .work/run/passes.jsonl
tail -n 1 "$backup_dir/good_pass.jsonl" >> .work/run/passes.jsonl
assert_fields "blank middle line" state=invalid

# 11. Pass missing required tree field
head -n 1 "$backup_dir/good_pass.jsonl" > .work/run/passes.jsonl
printf '{"v":1,"type":"pass","n":1,"commit":"abc"}\n' >> .work/run/passes.jsonl
assert_fields "pass missing tree" state=invalid

# 12. Squashed marker before any pass
head -n 1 "$backup_dir/good_pass.jsonl" > .work/run/passes.jsonl
printf '{"v":1,"type":"squashed","through_pass":1,"commit":"abc"}\n' >> .work/run/passes.jsonl
assert_fields "squashed before any pass" state=invalid

# 13. Valid squashed state
cp "$backup_dir/good_pass.jsonl" .work/run/passes.jsonl
"$work" squash >/dev/null
assert_fields "valid squashed" \
  state=squashed clean=no latest_pass=pass:1 squashed_through=pass:1 head_is_latest_pass=no

# 14. Trailing line after squashed marker
tail -n 1 "$backup_dir/good_pass.jsonl" >> .work/run/passes.jsonl
assert_fields "line after squashed" state=invalid

if [ "$errors" -gt 0 ]; then
  printf 'check-work-status.sh: %d of %d case(s) failed\n' "$errors" "$cases" >&2
  exit 1
fi

printf 'OK: %d work.sh status case(s) passed\n' "$cases"
