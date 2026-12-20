#!/usr/bin/env bash
# Stop hook: before Claude ends its turn with uncommitted source changes, runs
# the Test command from the Commands section of CLAUDE.md. If it fails, exit 2
# keeps Claude working and sends the tail of the output back. "Done" then rests
# on an exit code, not on the model's word.
# Blocks once per stop: when Claude is already continuing because of this hook
# (stop_hook_active), it may stop, so a box that stays red ends in a report
# ("When stuck" in CLAUDE.md) instead of a loop.

input=$(cat)
printf '%s' "$input" | grep -qE '"stop_hook_active"[[:space:]]*:[[:space:]]*true' && exit 0

cd "${CLAUDE_PROJECT_DIR:-.}" 2>/dev/null || exit 0
git rev-parse -q --verify HEAD >/dev/null 2>&1 || exit 0

# Same notion of "source" as the review gate in check-commit.sh.
changed=$( { git -c core.quotePath=false diff --name-only HEAD; git -c core.quotePath=false ls-files --others --exclude-standard; } 2>/dev/null \
  | sort -u | grep -vE '^(docs/|\.claude/|tmp/|\.reviewed$)|\.md$' | head -n 1)
[ -n "$changed" ] || exit 0

cmd=$(sed -nE 's/^- Test: `(.*)`[[:space:]]*$/\1/p' CLAUDE.md 2>/dev/null | head -n 1)
case "$cmd" in ''|'<'*) exit 0 ;; esac

out=$(bash -c "$cmd" 2>&1) && exit 0
{
  echo "Stop blocked: the Test command \`$cmd\` fails with uncommitted source changes. Last lines:"
  printf '%s\n' "$out" | tail -n 30
  echo "Fix the code (not the test), or, if this was already the second fix for the same failure, stop and report as 'When stuck' in CLAUDE.md says. If you are stopping to ask me something, say so; the next stop is let through."
} >&2
exit 2
