#!/usr/bin/env bash
# SessionStart hook: prints where the work stands, so a session started fresh,
# after /clear or after /compact begins at the right box. A SessionStart hook's
# stdout is added to Claude's context.

cd "${CLAUDE_PROJECT_DIR:-.}" || exit 0
[ -f docs/todo.md ] || exit 0

if grep -q '<What we are building' docs/PROJECT.md 2>/dev/null; then
  echo "Setup not done: docs/PROJECT.md is not filled in. Run the project-setup skill; write no code."
  exit 0
fi

box_line=$(grep -n -m1 '^- \[ \]' docs/todo.md | cut -d: -f1)
if [ -z "$box_line" ]; then
  echo "Every box in docs/todo.md is checked. Ask what comes next."
  exit 0
fi

echo "Current position (docs/todo.md):"
head -n "$box_line" docs/todo.md | grep '^## ' | tail -n 1
# The box line and its indented acceptance lines.
awk -v n="$box_line" 'NR == n { print; next } NR > n { if ($0 ~ /^  /) print; else exit }' docs/todo.md

changes=$(git status --short 2>/dev/null | head -n 10)
if [ -n "$changes" ]; then
  echo "Uncommitted changes (this box may be in progress):"
  echo "$changes"
fi
exit 0
