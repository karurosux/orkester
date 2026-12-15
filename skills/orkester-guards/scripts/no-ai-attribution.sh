#!/bin/sh
# git commit-msg hook. $1 is the file with the commit message. Non-zero exit rejects the commit.

msg_file=$1
[ -f "$msg_file" ] || exit 0

ai='(claude|anthropic|copilot|chatgpt|openai|gpt-?[0-9]|gemini|cursor|codex|devin|aider|windsurf)'
hits=$(grep -v '^#' "$msg_file" | grep -inE \
  -e "^[[:space:]]*co-authored-by:.*$ai" \
  -e "generated (with|by|using) .*$ai" \
  -e '🤖')

if [ -n "$hits" ]; then
  echo "Blocked by guard no-ai-attribution (.orkester/guards.md): the commit message has an AI attribution line." >&2
  echo "$hits" >&2
  echo "Remove the line and commit again." >&2
  exit 1
fi
exit 0
