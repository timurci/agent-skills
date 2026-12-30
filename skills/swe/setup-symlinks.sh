#!/usr/bin/env bash
# Interactively links the five skills into a target skills directory.
set -euo pipefail

caller_dir=$PWD
script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

SKILLS=(plan execute verify harden audit)

preview_links() {
  local target=$1 i=0 shown=3
  for skill in "${SKILLS[@]}"; do
    if [ "$i" -lt "$shown" ]; then
      printf '  %s/%s -> %s/%s\n' "$target" "$skill" "$script_dir" "$skill"
    fi
    i=$((i + 1))
  done
  if [ "$i" -gt "$shown" ]; then
    printf '  ... and %d more\n' "$((i - shown))"
  fi
}

setup_symlinks() {
  local home="${HOME:?HOME is not set}"
  local target="$home/.agents/skills" custom answer link conflicts=0

  printf 'Default target: %s\n' "$target"
  printf 'Preview:\n'
  preview_links "$target"

  printf 'Use this path, or enter a different path? [Enter = default]: '
  if ! IFS= read -r custom; then
    printf '\nAborted (no input).\n'
    return 1
  fi
  if [ -n "$custom" ]; then
    case "$custom" in
      '~') target="$home" ;;
      '~'/*) target="$home/${custom#\~/}" ;;
      '~'*)
        printf 'error: unsupported tilde path: %s (only ~ and ~/... are supported)\n' "$custom" >&2
        return 1
        ;;
      *) target="$custom" ;;
    esac
    case "$target" in
      /*) ;;
      *) target="$caller_dir/$target" ;;
    esac
    while [ "${target%/}" != "$target" ]; do target=${target%/}; done
    [ -n "$target" ] || target=/
    printf 'Preview:\n'
    preview_links "$target"
  fi

  printf 'Proceed? [y/N] '
  if ! IFS= read -r answer; then
    printf '\nAborted.\n'
    return 1
  fi
  case "$answer" in
    y|Y) ;;
    *) printf 'Aborted.\n'; return 1 ;;
  esac

  # Preflight all intended paths before creating anything.
  if { [ -e "$target" ] || [ -L "$target" ]; } && [ ! -d "$target" ]; then
    printf 'conflict: target exists and is not a directory: %s\n' "$target" >&2
    conflicts=$((conflicts + 1))
  fi
  for skill in "${SKILLS[@]}"; do
    link="$target/$skill"
    if [ -e "$link" ] || [ -L "$link" ]; then
      printf 'conflict: path already exists: %s\n' "$link" >&2
      conflicts=$((conflicts + 1))
    fi
  done
  if [ "$conflicts" -gt 0 ]; then
    printf 'setup-symlinks.sh: %d conflict(s) found; nothing created\n' "$conflicts" >&2
    return 1
  fi

  mkdir -p "$target"
  for skill in "${SKILLS[@]}"; do
    ln -s "$script_dir/$skill" "$target/$skill"
  done
  printf 'OK: linked %d skills into %s\n' "${#SKILLS[@]}" "$target"
}

usage_error() {
  printf 'usage: setup-symlinks.sh [help]\n' >&2
  exit 1
}

help() {
  cat <<'EOF'
usage: setup-symlinks.sh [help]

With no arguments, interactively link the five skills into $HOME/.agents/skills
by default, with a preview, an option to choose another path, and an
all-or-nothing abort on conflicts.

help: show this short description.
EOF
}

if [ $# -gt 0 ]; then
  case "$1" in
    help)
      [ $# -eq 1 ] || usage_error
      help
      exit 0
      ;;
    *)
      usage_error
      ;;
  esac
fi

setup_symlinks
