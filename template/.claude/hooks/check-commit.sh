#!/usr/bin/env bash
# PreToolUse hook: blocks a git commit whose message carries Claude attribution
# or whose title is not Conventional Commits. Reads the tool call JSON on stdin.
# Works on the raw JSON with grep/sed so it needs no jq (Git Bash on Windows).
# Exit 2 blocks the call and sends stderr back to Claude; exit 0 lets it through.

input=$(cat)

printf '%s' "$input" | grep -qE 'git([[:space:]]+-C[[:space:]]+[^[:space:]]+)?[[:space:]]+commit' || exit 0

if printf '%s' "$input" | grep -qiE 'co-authored-by|generated with \[?claude|claude-session|noreply@anthropic\.com'; then
  echo "Blocked: the commit message contains Claude attribution (Co-Authored-By / Generated with Claude / Claude-Session). Commits go out under the user's git identity only; remove those lines." >&2
  exit 2
fi

# Title check only for an inline -m "..." or -m '...' message. In the JSON the
# double quote arrives escaped as \". --amend --no-edit, -F and $(...) are skipped.
title=$(printf '%s' "$input" | grep -oE "[[:space:]]-m[[:space:]]+(\\\\\"|')[^\"'\\\\]*" | head -n 1 | sed -E "s/^[[:space:]]-m[[:space:]]+(\\\\\"|')//")

[ -z "$title" ] && exit 0
case "$title" in '$'*) exit 0 ;; esac

if ! printf '%s' "$title" | grep -qE '^(feat|fix|docs|chore|refactor|test|perf)(\([a-z0-9._-]+\))?!?: [^[:space:]]'; then
  echo "Blocked: commit title \"$title\" is not Conventional Commits. Use <type>: <description> with type one of feat, fix, docs, chore, refactor, test, perf." >&2
  exit 2
fi

exit 0
