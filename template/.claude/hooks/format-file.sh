#!/usr/bin/env bash
# PostToolUse hook: formats the file Claude just edited or wrote, so format
# errors don't wait for the pre-commit check. Reads the tool call JSON on stdin;
# grep/sed only, no jq (Git Bash on Windows). Never blocks: always exits 0.

input=$(cat)
file=$(printf '%s' "$input" \
  | grep -oE '"file_path"[[:space:]]*:[[:space:]]*"[^"]*"' | head -n 1 \
  | sed -E 's/^"file_path"[[:space:]]*:[[:space:]]*"//; s/"$//; s/\\\\/\\/g')
[ -f "$file" ] || exit 0

# Filled in by project-setup: one line per file type, the formatter takes the file path.
case "$file" in
  # *.py) ruff format "$file" ;;
  # *.ts|*.tsx|*.js|*.json|*.css) npx --no-install prettier --write "$file" ;;
  # *.rs) rustfmt --edition <edition> -- "$file" ;;
  *) ;;
esac >/dev/null 2>&1
exit 0
