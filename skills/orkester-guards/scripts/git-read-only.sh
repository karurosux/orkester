#!/bin/sh
# Claude Code PreToolUse hook for Bash. Exit 2 blocks the call; stderr goes back to the agent.
# Input: the hook JSON on stdin, or a plain command with --command "<cmd>" for tests.

if [ "$1" = "--command" ]; then
  cmd=$2
else
  input=$(cat)
  if command -v jq >/dev/null 2>&1; then
    cmd=$(printf '%s' "$input" | jq -r '.tool_input.command // empty')
  else
    cmd=$(printf '%s' "$input" | sed -n 's/.*"command"[[:space:]]*:[[:space:]]*"\(.*\)".*/\1/p' | sed 's/\\n/\n/g; s/\\"/"/g')
  fi
fi

block() {
  echo "Blocked by guard git-read-only (.orkester/guards.md): $1. Agents do not write to git. The user commits, branches and pushes. Use git status, diff, log or show to read changes." >&2
  exit 2
}

has_arg() {
  want=$1; shift
  for a in "$@"; do
    case $a in $want) return 0 ;; esac
  done
  return 1
}

first_non_option() {
  for a in "$@"; do
    case $a in -*) ;; *) return 0 ;; esac
  done
  return 1
}

check_git() {
  while [ $# -gt 0 ]; do
    case $1 in
      -C|-c|--git-dir|--work-tree|--namespace|--exec-path) shift 2 ;;
      -*) shift ;;
      *) break ;;
    esac
  done
  [ $# -eq 0 ] && return 0
  sub=$1; shift
  case $sub in
    commit|push|pull|merge|rebase|reset|checkout|switch|restore|cherry-pick|revert|am|apply|clean|rm|mv|add|init|commit-tree|update-ref|filter-branch|filter-repo|notes|replace|submodule)
      block "git $sub" ;;
    branch)
      for a in "$@"; do
        case $a in -d|-D|-m|-M|-c|-C|-f|-u|--delete|--move|--copy|--force|--set-upstream-to*|--unset-upstream|--edit-description) block "git branch $a" ;; esac
      done
      if first_non_option "$@" && ! has_arg '-l' "$@" && ! has_arg '--list' "$@" && ! has_arg '--contains' "$@" && ! has_arg '--merged' "$@" && ! has_arg '--no-merged' "$@"; then
        block "git branch <name>"
      fi ;;
    tag)
      for a in "$@"; do
        case $a in -d|-a|-s|-f|-u|-m|-F|--delete|--annotate|--sign|--force) block "git tag $a" ;; esac
      done
      if first_non_option "$@" && ! has_arg '-l' "$@" && ! has_arg '--list' "$@"; then
        block "git tag <name>"
      fi ;;
    stash)
      case $1 in list|show) ;; *) block "git stash" ;; esac ;;
    worktree)
      case $1 in list) ;; *) block "git worktree $1" ;; esac ;;
    remote)
      case $1 in add|remove|rm|rename|set-url|set-head|set-branches|prune|update) block "git remote $1" ;; esac ;;
    config)
      for a in "$@"; do
        case $a in --unset*|--add|--replace-all|-e|--edit|--remove-section|--rename-section) block "git config $a" ;; esac
      done
      n=0
      for a in "$@"; do case $a in -*) ;; *) n=$((n+1)) ;; esac; done
      [ $n -ge 2 ] && block "git config <key> <value>" ;;
  esac
  return 0
}

check_gh() {
  case "$1 $2" in
    "pr create"|"pr merge"|"repo sync"|"repo create"|"release create") block "gh $1 $2" ;;
  esac
  return 0
}

check_segment() {
  set -f
  set -- $1
  set +f
  while [ $# -gt 0 ]; do
    case $1 in
      *=*|sudo|env|command|exec|nohup|time|nice|xargs|-*) shift ;;
      *) break ;;
    esac
  done
  [ $# -eq 0 ] && return 0
  prog=$1; shift
  case $prog in
    git|*/git) check_git "$@" ;;
    gh|*/gh) check_gh "$@" ;;
  esac
}

segments=$(printf '%s\n' "$cmd" | tr ';&|()`"{}'"'" '\n\n\n\n\n\n\n\n\n')
old_ifs=$IFS
IFS='
'
for seg in $segments; do
  IFS=$old_ifs
  check_segment "$seg"
done
exit 0
