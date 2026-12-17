#!/usr/bin/env bash
# Transient .work/run helpers for the swe skill suite. Run from the repo root.
set -euo pipefail

fail() { printf 'work.sh: %s\n' "$*" >&2; exit 1; }

require_base() {
  [ -s .work/run/base ] || fail "missing .work/run/base (run: work.sh base <ref>)"
  local base
  base=$(cat .work/run/base)
  git cat-file -e "${base}^{commit}" 2>/dev/null || fail "invalid base commit: $base"
  git merge-base --is-ancestor "$base" HEAD || fail "base commit is not an ancestor of HEAD: $base"
  printf '%s' "$base"
}

cmd=${1:-}
case "$cmd" in
  base)
    [ $# -eq 2 ] || fail "usage: work.sh base <ref>"
    mkdir -p .work/run
    git rev-parse --verify "${2}^{commit}" > .work/run/base
    cat .work/run/base
    ;;
  check-base)
    base=$(require_base)
    printf '%s\n' "$base"
    ;;
  diff)
    base=$(require_base)
    mkdir -p .work/run
    rm -f .work/run/verify.index .work/run/verify.diff
    GIT_INDEX_FILE=.work/run/verify.index git read-tree "$base"
    GIT_INDEX_FILE=.work/run/verify.index git add -A
    GIT_INDEX_FILE=.work/run/verify.index git diff --cached "$base" > .work/run/verify.diff
    rm -f .work/run/verify.index
    printf '%s\n' .work/run/verify.diff
    ;;
  snapshot)
    mkdir -p .work/run
    rm -f .work/run/pre-impl.index
    GIT_INDEX_FILE=.work/run/pre-impl.index git read-tree HEAD
    GIT_INDEX_FILE=.work/run/pre-impl.index git add -A
    GIT_INDEX_FILE=.work/run/pre-impl.index git write-tree > .work/run/pre-impl.tree
    rm -f .work/run/pre-impl.index
    cat .work/run/pre-impl.tree
    ;;
  changed)
    [ -s .work/run/pre-impl.tree ] || fail "missing .work/run/pre-impl.tree (run: work.sh snapshot)"
    tree=$(cat .work/run/pre-impl.tree)
    rm -f .work/run/post-impl.index
    GIT_INDEX_FILE=.work/run/post-impl.index git read-tree HEAD
    GIT_INDEX_FILE=.work/run/post-impl.index git add -A
    GIT_INDEX_FILE=.work/run/post-impl.index git diff-index --name-status "$tree"
    rm -f .work/run/post-impl.index
    ;;
  *)
    fail "usage: work.sh {base <ref>|check-base|diff|snapshot|changed}"
    ;;
esac
