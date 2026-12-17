#!/bin/sh
# Tests for swe-ledger revalidate (HIT/MISS, HEAD content, git log, probe safety).

set -u

tests_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
swe_ledger="$tests_dir/../swe-ledger"

tmp=$(mktemp -d "${TMPDIR:-/tmp}/test-swe-ledger.XXXXXX")
cleanup() {
  [ -n "$tmp" ] && [ -d "$tmp" ] && rm -rf "$tmp"
}
trap cleanup EXIT INT TERM HUP

failures=0
pass_count=0

pass() {
  pass_count=$((pass_count + 1))
}

fail() {
  failures=$((failures + 1))
  printf 'FAIL: %s\n' "$1" >&2
}

run_ok() {
  desc=$1
  shift
  if "$@" >"$tmp/out" 2>"$tmp/err"; then
    pass
  else
    fail "$desc"
    printf '  command: %s\n' "$*" >&2
    printf '  stdout: %s\n' "$(cat "$tmp/out")" >&2
    printf '  stderr: %s\n' "$(cat "$tmp/err")" >&2
  fi
}

run_fail() {
  desc=$1
  shift
  if "$@" >"$tmp/out" 2>"$tmp/err"; then
    fail "$desc (expected nonzero exit)"
    printf '  stdout: %s\n' "$(cat "$tmp/out")" >&2
  else
    pass
  fi
}

entry_result() {
  awk -v n="$1" '
    $0 == "entry: " n { found = 1; next }
    found && /^result:/ { print $2; exit }
  ' "$tmp/out"
}

entry_line() {
  awk -v n="$1" -v key="$2" '
    $0 == "entry: " n { found = 1; next }
    found && index($0, key ":") == 1 {
      v = substr($0, length(key) + 2)
      sub(/^[[:space:]]+/, "", v)
      sub(/[[:space:]]+$/, "", v)
      print v
      exit
    }
  ' "$tmp/out"
}

# ---------------------------------------------------------------------------
# Scratch repository
# ---------------------------------------------------------------------------
repo="$tmp/repo"
mkdir -p "$repo"
cd "$repo" || {
  echo "test-swe-ledger: cannot cd to scratch repo" >&2
  exit 1
}
git init -q
git config user.email "test@example.com"
git config user.name "Test User"

mkdir -p src tests .work/ledger
cat > README.md <<'EOF'
scratch repo
EOF
cat > src/a.sh <<'EOF'
# badPattern lives here
echo a
EOF
cat > src/b.sh <<'EOF'
# safe content only
echo b
EOF
cat > src/deleted.sh <<'EOF'
# goneThing lives here
EOF
cat > tests/guard.sh <<'EOF'
#!/bin/sh
exit 0
EOF
git add -A
GIT_AUTHOR_DATE="2020-01-01T00:00:00+0000" GIT_COMMITTER_DATE="2020-01-01T00:00:00+0000" \
  git commit -qm "old touch a"

cat > src/a.sh <<'EOF'
# badPattern still lives here
echo a
EOF
rm -f src/deleted.sh
git add -A
GIT_AUTHOR_DATE="2024-06-01T00:00:00+0000" GIT_COMMITTER_DATE="2024-06-01T00:00:00+0000" \
  git commit -qm "recent touch a and remove deleted area"

# Leave an uncommitted change that removes the pattern from the worktree.
cat > src/a.sh <<'EOF'
# safe worktree content
EOF

# The guard-file-exists/missing fixtures only demonstrate the helper's HIT/MISS
# behavior for existence probes (`test -f`); the helper does not judge whether
# a guard "already covers" a candidate, so the names do not claim that judgment.
cat > .work/ledger/harden-candidates.md <<'EOF'
# Harden Ledger

## Entries
### still-hits
- **Kind:** `smell`
- **Task-IDs:** `20240101-task-one`, `20240202-task-two`
- **Status:** `open`
- **Probe:** `grep -q badPattern src/a.sh`
- **Seen:**
  - `src/a.sh:1 @ 20240101-task-one`
  - `src/a.sh:2 @ 20240202-task-two`

### fixed-miss
- **Kind:** `gap`
- **Task-IDs:** `20240303-task-three`
- **Status:** `open`
- **Probe:** `grep -q fixedThing src/b.sh`
- **Seen:**
  - `src/b.sh:1 @ 20240303-task-three`

### area-deleted
- **Kind:** `smell`
- **Task-IDs:** `20240303-task-three`
- **Status:** `open`
- **Probe:** `grep -q goneThing src/deleted.sh`
- **Seen:**
  - `src/deleted.sh:1 @ 20240303-task-three`

### guard-file-exists
- **Kind:** `gap`
- **Task-IDs:** `20240404-task-four`
- **Status:** `declined (n=1)`
- **Probe:** `test -f tests/guard.sh`
- **Seen:**
  - `tests/guard.sh:1 @ 20240404-task-four`

### guard-file-missing
- **Kind:** `gap`
- **Task-IDs:** `20240404-task-four`
- **Status:** `open`
- **Probe:** `test -f tests/missing-guard.sh`
- **Seen:**
  - `tests/missing-guard.sh:1 @ 20240404-task-four`

### git-grep-hits
- **Kind:** `smell`
- **Task-IDs:** `20240101-task-one`
- **Status:** `open`
- **Probe:** `git grep -q badPattern -- src/a.sh`
- **Seen:**
  - `src/a.sh:1 @ 20240101-task-one`

### quoted-pattern
- **Kind:** `smell`
- **Task-IDs:** `20240101-task-one`
- **Status:** `open`
- **Probe:** `grep -q "badPattern" src/a.sh`
- **Seen:**
  - `src/a.sh:1 @ 20240101-task-one`

### quoted-anchor
- **Kind:** `smell`
- **Task-IDs:** `20240101-task-one`
- **Status:** `open`
- **Probe:** `grep -q '^# badPattern still lives here$' src/a.sh`
- **Seen:**
  - `src/a.sh:1 @ 20240101-task-one`
EOF

# ---------------------------------------------------------------------------
# Default ledger, HIT/MISS, metadata, HEAD content and git log.
# ---------------------------------------------------------------------------
run_ok "revalidate default ledger" "$swe_ledger" revalidate

[ "$(entry_result still-hits)" = "HIT" ] && pass || fail "still-hits should be HIT at HEAD"
[ "$(entry_result fixed-miss)" = "MISS" ] && pass || fail "fixed-miss should be MISS"
[ "$(entry_result area-deleted)" = "MISS" ] && pass || fail "area-deleted should be MISS"
[ "$(entry_result guard-file-exists)" = "HIT" ] && pass || fail "guard-file-exists existence probe should be HIT"
[ "$(entry_result guard-file-missing)" = "MISS" ] && pass || fail "guard-file-missing existence probe should be MISS"
[ "$(entry_result git-grep-hits)" = "HIT" ] && pass || fail "git grep probe should be HIT"
[ "$(entry_result quoted-pattern)" = "HIT" ] && pass || fail "quoted pattern probe should be HIT"
[ "$(entry_result quoted-anchor)" = "HIT" ] && pass || fail "quoted regex end-anchor probe should be HIT"

entry_line still-hits tasks | grep -F "distinct: 2" >/dev/null \
  && pass || fail "still-hits should report 2 distinct Task-IDs"
[ "$(entry_line still-hits kind)" = "smell" ] && pass || fail "kind metadata missing"
[ "$(entry_line still-hits status)" = "open" ] && pass || fail "status metadata missing"
entry_line still-hits probe | grep -F "grep -q badPattern src/a.sh" >/dev/null \
  && pass || fail "probe metadata missing"
entry_line area-deleted tasks | grep -F "distinct: 1" >/dev/null \
  && pass || fail "area-deleted should report 1 distinct Task-ID"

# Seen file:line is stripped for the log paths.
entry_line still-hits paths | grep -F "src/a.sh" >/dev/null \
  && pass || fail "paths should strip :line"
entry_line still-hits paths | grep -F "src/a.sh:" >/dev/null \
  && fail "paths should not include :line" || pass

# git log --since uses the earliest Task-ID and is filtered by seen paths.
# The since value may carry an explicit T00:00:00 (same-day inclusion, below).
grep -E "git-log: --since=2024-01-01(T00:00:00)? -- src/a\.sh" "$tmp/out" >/dev/null \
  && pass || fail "git log since/path header missing"
grep -F "recent touch a" "$tmp/out" >/dev/null \
  && pass || fail "git log should include the recent commit"
grep -F "old touch a" "$tmp/out" >/dev/null \
  && fail "git log should exclude commits before earliest Task-ID" || pass

# The worktree has safe content, but probes run at HEAD and still hit.
grep -F "badPattern" src/a.sh >/dev/null \
  && fail "test setup: worktree should not contain badPattern" || pass

# Explicit --ledger path.
run_ok "--ledger path" "$swe_ledger" revalidate --ledger ".work/ledger/harden-candidates.md"
[ "$(entry_result still-hits)" = "HIT" ] && pass || fail "--ledger run should still report HIT"

# Empty ledger.
cat > "$tmp/empty-ledger.md" <<'EOF'
# Harden Ledger

## Entries
None
EOF
run_ok "empty ledger" "$swe_ledger" revalidate --ledger "$tmp/empty-ledger.md"
grep -F "entries: 0" "$tmp/out" >/dev/null && pass || fail "empty ledger should report entries: 0"

# Absent default ledger is empty (harden can run before any ledger exists),
# while an explicitly requested missing ledger path is an error.
mv .work/ledger/harden-candidates.md "$tmp/held-ledger.md"
run_ok "absent default ledger" "$swe_ledger" revalidate
grep -F "entries: 0" "$tmp/out" >/dev/null && pass || fail "absent default ledger should report entries: 0"
run_fail "explicit missing ledger" "$swe_ledger" revalidate --ledger "$tmp/does-not-exist.md"
mv "$tmp/held-ledger.md" .work/ledger/harden-candidates.md

# ---------------------------------------------------------------------------
# git grep --cached must read HEAD state, not the live index.
# ---------------------------------------------------------------------------
cat > "$tmp/cached-ledger.md" <<'EOF'
# Harden Ledger

## Entries
### git-grep-cached
- **Kind:** `smell`
- **Task-IDs:** `20240101-task-one`
- **Status:** `open`
- **Probe:** `git grep --cached badPattern -- src/a.sh`
- **Seen:**
  - `src/a.sh:1 @ 20240101-task-one`
EOF

run_ok "git grep --cached before staging" "$swe_ledger" revalidate --ledger "$tmp/cached-ledger.md"
[ "$(entry_result git-grep-cached)" = "HIT" ] && pass || fail "git grep --cached probe should HIT before staging"

# Stage worktree content that drops badPattern, so the live index differs from HEAD.
git add src/a.sh
if git grep --cached -q badPattern -- src/a.sh >/dev/null 2>&1; then
  fail "test setup: live index should not contain badPattern after staging"
else
  pass
fi

run_ok "git grep --cached reads HEAD index" "$swe_ledger" revalidate --ledger "$tmp/cached-ledger.md"
[ "$(entry_result git-grep-cached)" = "HIT" ] && pass || fail "git grep --cached probe should HIT HEAD content despite live index"

# Restore the live index from HEAD so later checks are unaffected.
git read-tree HEAD
if git grep --cached -q badPattern -- src/a.sh >/dev/null 2>&1; then
  pass
else
  fail "test setup: live index should contain badPattern after restore"
fi

# ---------------------------------------------------------------------------
# Reject non-read-only probes.
# ---------------------------------------------------------------------------
reject_ledger="$tmp/reject-ledger.md"
write_reject_ledger() {
  probe=$1
  cat > "$reject_ledger" <<EOF
# Harden Ledger

## Entries
### unsafe
- **Kind:** \`smell\`
- **Task-IDs:** \`20240101-task-one\`
- **Status:** \`open\`
- **Probe:** \`$probe\`
- **Seen:**
  - \`src/a.sh:1 @ 20240101-task-one\`
EOF
}

reject_probe() {
  desc=$1
  probe=$2
  write_reject_ledger "$probe"
  if "$swe_ledger" revalidate --ledger "$reject_ledger" >"$tmp/out" 2>"$tmp/err"; then
    fail "$desc (expected nonzero exit)"
    printf '  stdout: %s\n' "$(cat "$tmp/out")" >&2
  else
    if [ -s "$tmp/err" ]; then
      pass
    else
      fail "$desc (expected an error on stderr)"
    fi
  fi
}

reject_probe "reject rm" "rm -rf src"
reject_probe "reject redirect" "grep -q badPattern src/a.sh > /dev/null"
reject_probe "reject semicolon" "grep -q badPattern src/a.sh; rm -f src/a.sh"
reject_probe "reject ampersand" "grep -q badPattern src/a.sh &"
reject_probe "reject pipe" "grep -q badPattern src/a.sh | cat"
reject_probe "reject backtick command substitution" "grep -q \`echo badPattern\` src/a.sh"
reject_probe "reject dollar command substitution" "grep -q \$(echo badPattern) src/a.sh"
reject_probe "reject non-allowlisted command" "find . -name a.sh"
reject_probe "reject git non-grep" "git status"
reject_probe "reject echo" "echo badPattern"
reject_probe "reject malformed quoting" "grep -q 'badPattern src/a.sh"

# Option-level execution escapes.
reject_probe "reject rg --pre" "rg --pre /tmp/x"
reject_probe "reject rg --pre=" "rg --pre=/tmp/x"
reject_probe "reject rg quoted --pre" 'rg "--pre" /tmp/x'
reject_probe "reject rg concatenated --pre" "rg --p''re /tmp/x"
reject_probe "reject rg parameter expansion" 'rg --pr${x}e /tmp/x'
reject_probe "reject rg ANSI-C quoting" "rg \$'--pre' /tmp/x"
reject_probe "reject rg locale quoting" 'rg $"--pre" /tmp/x'
reject_probe "reject git grep -O" "git grep -O/bin/sh badPattern -- src/a.sh"
reject_probe "reject git grep -nO cluster" "git grep -nO/bin/sh badPattern -- src/a.sh"
reject_probe "reject git grep --open-files-in-pager=" "git grep --open-files-in-pager=/bin/sh badPattern -- src/a.sh"
reject_probe "reject git grep --textconv" "git grep --textconv badPattern -- src/a.sh"

# Expansion smuggling: any $ outside single quotes can inject extra probe
# arguments when the probe is later run via sh -c.
reject_probe 'reject dollar-star smuggling' 'grep -q $* src/a.sh'
reject_probe 'reject dollar-at smuggling' 'grep -q $@ src/a.sh'
reject_probe 'reject dollar-hash smuggling' 'grep -q $# src/a.sh'
reject_probe 'reject dollar-question smuggling' 'grep -q $? src/a.sh'

# rg option-level execution escape.
reject_probe 'reject rg --hostname-bin=' 'rg --hostname-bin=/tmp/x badPattern src/a.sh'
reject_probe 'reject rg --hostname-bin' 'rg --hostname-bin /tmp/x badPattern src/a.sh'

# ---------------------------------------------------------------------------
# Missing/unexecutable probe tool (exit 126/127) is an error, not a MISS.
# A fake rg on PATH exits 127/126 exactly as a missing/unexecutable tool
# would under sh -c, so a missing rg can never cause false retirement.
# ---------------------------------------------------------------------------
mkdir -p "$tmp/fakebin"
cat > "$tmp/missing-tool-ledger.md" <<'EOF'
# Harden Ledger

## Entries
### missing-tool
- **Kind:** `smell`
- **Task-IDs:** `20240101-task-one`
- **Status:** `open`
- **Probe:** `rg -q badPattern src/a.sh`
- **Seen:**
  - `src/a.sh:1 @ 20240101-task-one`
EOF

expect_missing_tool_error() {
  fake_rc=$1
  desc=$2
  {
    printf '#!/bin/sh\n'
    printf 'exit %s\n' "$fake_rc"
  } > "$tmp/fakebin/rg"
  chmod +x "$tmp/fakebin/rg"
  if PATH="$tmp/fakebin:$PATH" "$swe_ledger" revalidate --ledger "$tmp/missing-tool-ledger.md" >"$tmp/out" 2>"$tmp/err"; then
    fail "$desc should exit nonzero (expected nonzero exit)"
    printf '  stdout: %s\n' "$(cat "$tmp/out")" >&2
  else
    pass
  fi
  grep -F "probe command not found/executable" "$tmp/err" >/dev/null \
    && pass || fail "$desc should report 'probe command not found/executable' on stderr"
  if grep -Fq "result: MISS" "$tmp/out"; then
    fail "$desc must not be reported as MISS"
  else
    pass
  fi
}

expect_missing_tool_error 127 "missing tool (exit 127)"
expect_missing_tool_error 126 "unexecutable tool (exit 126)"

# ---------------------------------------------------------------------------
# @scope Seen paths parse on the last @, and git log --since includes
# commits made on the earliest Task-ID date (explicit T00:00:00).
# ---------------------------------------------------------------------------
mkdir -p "packages/@scope/pkg"
cat > "packages/@scope/pkg/a.ts" <<'EOF'
// badPattern in a scoped package
EOF
git add "packages/@scope/pkg/a.ts"
git commit -qm "scoped package touch"

cat > src/sameday.sh <<'EOF'
# sameDayPattern lives here
EOF
git add src/sameday.sh
GIT_AUTHOR_DATE="2024-01-01T00:00:30+0000" GIT_COMMITTER_DATE="2024-01-01T00:00:30+0000" \
  git commit -qm "same-day early commit"

cat > "$tmp/scope-ledger.md" <<'EOF'
# Harden Ledger

## Entries
### scoped-seen
- **Kind:** `smell`
- **Task-IDs:** `20240101-task-one`
- **Status:** `open`
- **Probe:** `grep -q badPattern packages/@scope/pkg/a.ts`
- **Seen:**
  - `packages/@scope/pkg/a.ts:1 @ 20240101-task-one`
EOF

run_ok "@scope Seen path revalidate" "$swe_ledger" revalidate --ledger "$tmp/scope-ledger.md"
[ "$(entry_result scoped-seen)" = "HIT" ] && pass || fail "@scope Seen probe should HIT at HEAD"
entry_line scoped-seen paths | grep -F "packages/@scope/pkg/a.ts" >/dev/null \
  && pass || fail "@scope Seen path should parse to the full scoped path"
grep -E "git-log: --since=2024-01-01(T00:00:00)? -- packages/@scope/pkg/a\.ts" "$tmp/out" >/dev/null \
  && pass || fail "@scope git log header should use the full scoped path"

cat > "$tmp/sameday-ledger.md" <<'EOF'
# Harden Ledger

## Entries
### same-day
- **Kind:** `smell`
- **Task-IDs:** `20240101-sameday-task`
- **Status:** `open`
- **Probe:** `grep -q sameDayPattern src/sameday.sh`
- **Seen:**
  - `src/sameday.sh:1 @ 20240101-sameday-task`
EOF

run_ok "same-day git log revalidate" "$swe_ledger" revalidate --ledger "$tmp/sameday-ledger.md"
[ "$(entry_result same-day)" = "HIT" ] && pass || fail "same-day probe should HIT at HEAD"
grep -F "same-day early commit" "$tmp/out" >/dev/null \
  && pass || fail "git log --since with explicit T00:00:00 should include same-day commits"

printf 'test-swe-ledger: %s passed, %s failed\n' "$pass_count" "$failures"
if [ "$failures" -ne 0 ]; then
  exit 1
fi
exit 0
