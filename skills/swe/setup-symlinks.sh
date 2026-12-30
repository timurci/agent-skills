#!/usr/bin/env bash
# Interactively links the five skills into a target skills directory.
set -euo pipefail

caller_dir=$PWD
script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

SKILLS=(plan execute verify harden audit)

# Enable colors only for interactive terminal output with color allowed.
if [ -t 1 ] && [ -z "${NO_COLOR:-}" ] && [ "${TERM:-dumb}" != "dumb" ]; then
  esc=$'\033'
  bold="${esc}[1m"
  dim="${esc}[2m"
  cyan="${esc}[36m"
  green="${esc}[32m"
  red="${esc}[31m"
  yellow="${esc}[33m"
  reset="${esc}[0m"
else
  bold=''
  dim=''
  cyan=''
  green=''
  red=''
  yellow=''
  reset=''
fi

# Print a path relative to $HOME or $caller_dir when it lies inside one of
# them, choosing the most specific match; otherwise print the absolute path.
abbreviate_path() {
  local path=$1
  while [ "$path" != "/" ] && [ "${path%/}" != "$path" ]; do
    path=${path%/}
  done

  local best_len=-1 best_display=''
  local which base prefix candidate match_len
  for which in home caller; do
    if [ "$which" = home ]; then
      base=${HOME:-}
      prefix='~'
    else
      base=${caller_dir:-}
      prefix='.'
    fi
    [ -n "$base" ] || continue
    while [ "$base" != "/" ] && [ "${base%/}" != "$base" ]; do
      base=${base%/}
    done

    if [ "$path" = "$base" ]; then
      candidate=$prefix
      match_len=${#base}
    elif [ "$base" = "/" ]; then
      candidate="$prefix/${path#/}"
      match_len=1
    else
      case "$path" in
        "$base"/*)
          candidate="$prefix/${path#"$base"/}"
          match_len=${#base}
          ;;
        *) continue ;;
      esac
    fi

    if [ "$match_len" -gt "$best_len" ]; then
      best_len=$match_len
      best_display=$candidate
    fi
  done

  if [ "$best_len" -ge 0 ]; then
    printf '%s' "$best_display"
  else
    printf '%s' "$path"
  fi
}

preview_links() {
  local target=$1
  local -a destinations=() sources=()
  local skill dest src width max_width=0 i

  for skill in "${SKILLS[@]}"; do
    dest=$(abbreviate_path "$target/$skill")
    src=$(abbreviate_path "$script_dir/$skill")
    destinations+=("$dest")
    sources+=("$src")
    width=${#dest}
    if [ "$width" -gt "$max_width" ]; then
      max_width=$width
    fi
  done

  printf '%sLinks to create:%s\n' "${bold}${cyan}" "$reset"
  for i in "${!SKILLS[@]}"; do
    printf '  %-*s  %s-> %s%s\n' \
      "$max_width" "${destinations[$i]}" "$dim" "${sources[$i]}" "$reset"
  done
}

setup_symlinks() {
  local home="${HOME:?HOME is not set}"
  local default_target="$home/.agents/skills"
  local target=$default_target custom answer link conflicts=0
  local target_display
  local -a read_opts=(-r)
  if [ -t 0 ]; then
    read_opts+=(-e)
  fi

  printf '%sInstall location%s [%s%s%s]: ' \
    "$bold" "$reset" "$cyan" "$(abbreviate_path "$default_target")" "$reset"
  if ! IFS= read "${read_opts[@]}" custom; then
    printf '\n%sAborted (no input).%s\n' "$yellow" "$reset"
    return 1
  fi
  if [ -n "$custom" ]; then
    case "$custom" in
      '~') target="$home" ;;
      '~'/*) target="$home/${custom#\~/}" ;;
      '~'*)
        printf '%serror:%s unsupported tilde path: %s (only ~ and ~/... are supported)\n' \
          "$red" "$reset" "$custom" >&2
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
  fi

  target_display=$(abbreviate_path "$target")
  printf '\n%sTarget:%s %s\n' "${bold}${cyan}" "$reset" "$target_display"
  preview_links "$target"

  printf '\n%sCreate %d links?%s [y/N]: ' "$bold" "${#SKILLS[@]}" "$reset"
  if ! IFS= read -r answer; then
    printf '\n%sAborted (no input).%s\n' "$yellow" "$reset"
    return 1
  fi
  case "$answer" in
    y|Y) ;;
    *) printf '%sAborted; nothing created.%s\n' "$yellow" "$reset"; return 1 ;;
  esac

  # Preflight all intended paths before creating anything.
  if { [ -e "$target" ] || [ -L "$target" ]; } && [ ! -d "$target" ]; then
    printf '%sconflict: target exists and is not a directory: %s%s\n' \
      "$red" "$target_display" "$reset" >&2
    conflicts=$((conflicts + 1))
  fi
  for skill in "${SKILLS[@]}"; do
    link="$target/$skill"
    if [ -e "$link" ] || [ -L "$link" ]; then
      printf '%sconflict: path already exists: %s%s\n' \
        "$red" "$(abbreviate_path "$link")" "$reset" >&2
      conflicts=$((conflicts + 1))
    fi
  done
  if [ "$conflicts" -gt 0 ]; then
    printf '%s%ssetup-symlinks.sh: %d conflict(s) found; nothing created%s\n' \
      "$bold" "$red" "$conflicts" "$reset" >&2
    return 1
  fi

  mkdir -p "$target"
  for skill in "${SKILLS[@]}"; do
    ln -s "$script_dir/$skill" "$target/$skill"
  done
  printf '%s✓ Linked %d skills into %s%s\n' \
    "$green" "${#SKILLS[@]}" "$target_display" "$reset"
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
