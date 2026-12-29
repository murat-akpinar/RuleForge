#!/usr/bin/env bash
# PreToolUse hook: blocks a force push and `git reset --hard` however they are
# spelled (a permission rule misses `git -C . push --force`), and a git commit
# whose message carries Claude attribution, whose title is not Conventional
# Commits, that is a feat/fix/refactor/perf made without a review, or that
# changes source while the Test command fails. Asks the user when the changes
# look like they carry a secret. Reads the tool call JSON on stdin. Works on the raw JSON with
# grep/sed so it needs no jq (Git Bash on Windows). Exit 2 blocks the call and
# sends stderr back to Claude; an "ask" decision on stdout asks the user.

input=$(cat)
git_re='git([[:space:]]+-[cC][[:space:]]+[^[:space:]]+)*[[:space:]]+'
commit_re="${git_re}commit"

# Raw JSON: a newline is \n and a quote is \", so a command ends at a backslash
# too, and a flag ends at a space, a quote, a backslash or the end.
flag_end='([[:space:]"\\]|$)'
if printf '%s' "$input" | grep -qE "${git_re}push[^;&|\\\\]*[[:space:]](--force[a-z-]*|-[a-zA-Z]*f[a-zA-Z]*)$flag_end|${git_re}push[^;&|\\\\]*[[:space:]]\+[^[:space:]]|${git_re}reset[^;&|\\\\]*[[:space:]]--hard$flag_end"; then
  echo "Blocked: force push and \`git reset --hard\` are never run (CLAUDE.md, Limits). Report what you wanted to undo and ask the user." >&2
  exit 2
fi

printf '%s' "$input" | grep -qE "$commit_re" || exit 0

if printf '%s' "$input" | grep -qiE 'co-authored-by|generated with \[?claude|claude-session|noreply@anthropic\.com'; then
  echo "Blocked: the commit message contains Claude attribution (Co-Authored-By / Generated with Claude / Claude-Session). Commits go out under the user's git identity only; remove those lines." >&2
  exit 2
fi

# Secrets in the changes about to be committed (tracked diff plus new files),
# the same pattern as the phase closure's history scan. Test fixtures can match
# too, so this asks instead of blocking; blocks below still win.
secrets=
if cd "${CLAUDE_PROJECT_DIR:-.}" 2>/dev/null && git rev-parse --git-dir >/dev/null 2>&1; then
  secret_re="^\+.*(password|secret|token|api[_-]?key)[a-z_]*[[:space:]]*[:=][[:space:]]*[\"']?[^\$\"'[:space:]<{][^[:space:]]{5,}"
  secrets=$( { git diff -U0 HEAD -- . ':!.env.example' 2>/dev/null
               git ls-files -z --others --exclude-standard -- . ':!.env.example' 2>/dev/null | xargs -0 -r grep -Ih '' 2>/dev/null | sed 's/^/+/'
             } | grep -Ei "$secret_re" | grep -vE 'environ|getenv|process\.env' | cut -c2-80 | head -n 3)
fi
finish() {
  if [ -n "$secrets" ]; then
    reason="These changes look like they hold a secret: $(printf '%s' "$secrets" | tr '\n' '|' | sed 's/|$//; s/|/ ; /g'). Approve only if it is a fake test value; a real one belongs in .env."
    reason=$(printf '%s' "$reason" | sed 's/\\/\\\\/g; s/"/\\"/g' | tr -d '\r\t')
    printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"ask","permissionDecisionReason":"%s"}}\n' "$reason"
  fi
  exit 0
}

# Title: the first line of the message, looked for only after "git ... commit".
# In the JSON a newline arrives as \n and a double quote as \", so a title runs
# until a quote or a backslash. Forms tried in order: heredoc, PowerShell
# here-string, then -m / -am / -m"..." / --message=... / --message "...".
q="'"
bs='\\'
title_chars="[^\"${q}${bs}]*"
pat_heredoc="<<-?${q}?[A-Za-z_]+${q}?${bs}n"
pat_herestring="@(${q}|${bs}\")${bs}n"
pat_m="(-[a-zA-Z]*m[[:space:]]*|--message[=[:space:]]+)(${bs}\"|${q})"

rest=$(printf '%s' "$input" | sed -E "s/.*${commit_re}//")
title_after() { printf '%s' "$rest" | grep -oE "$1$title_chars" | head -n 1 | sed -E "s/^$1//"; }

title=$(title_after "$pat_heredoc")
[ -z "$title" ] && title=$(title_after "$pat_herestring")
[ -z "$title" ] && title=$(title_after "$pat_m")

# No inline message (--amend --no-edit, -F file) or a variable: nothing to check.
[ -z "$title" ] && finish
case "$title" in '$'*) finish ;; esac

if ! printf '%s' "$title" | grep -qE '^(feat|fix|docs|chore|refactor|test|perf)(\([a-z0-9._-]+\))?!?: [^[:space:]]'; then
  echo "Blocked: commit title \"$title\" is not Conventional Commits. Use <type>: <description> with type one of feat, fix, docs, chore, refactor, test, perf." >&2
  exit 2
fi

cd "${CLAUDE_PROJECT_DIR:-.}" 2>/dev/null || finish
git rev-parse -q --verify HEAD >/dev/null 2>&1 || finish
changed=$( { git -c core.quotePath=false diff --name-only HEAD; git -c core.quotePath=false ls-files --others --exclude-standard; } 2>/dev/null \
  | sort -u | grep -vE '^(docs/|\.claude/|tmp/|\.reviewed$)|\.md$')
[ -n "$changed" ] || finish

# Review gate: a commit that changes behaviour needs a review newer than every
# changed source file. The review step ends with `touch .reviewed`.
marker=.reviewed
stale=
case "$title" in feat*|fix*|refactor*|perf*)
stale=$(printf '%s\n' "$changed" \
  | while IFS= read -r f; do
      [ -f "$f" ] || continue
      if [ ! -f "$marker" ] || [ "$f" -nt "$marker" ]; then printf '%s\n' "$f"; fi
    done | head -n 5) ;;
esac

if [ -n "$stale" ]; then
  echo "Blocked: these files changed after the last review (or there was none): $(printf '%s' "$stale" | tr '\n' ' ')" >&2
  echo "Run the review step of the Workflow in CLAUDE.md over the box's diff, then \`touch $marker\` as its own command and commit again. A touch inside the commit command runs after this check, so it doesn't count; touching without reviewing defeats the check." >&2
  exit 2
fi

# Test gate: any commit that changes source runs the Test command from the
# Commands section of CLAUDE.md. verify-on-stop.sh runs it too, but only sees
# uncommitted changes, so without this a red commit would pass.
cmd=$(sed -nE 's/^- Test: `(.*)`[[:space:]]*$/\1/p' CLAUDE.md 2>/dev/null | head -n 1)
case "$cmd" in ''|'<'*) finish ;; esac
if ! out=$(bash -c "$cmd" 2>&1); then
  {
    echo "Blocked: the Test command \`$cmd\` fails, so nothing is committed. Last lines:"
    printf '%s\n' "$out" | tail -n 30
    echo "Fix the code (not the test) and commit again; after two failed fixes follow 'When stuck' in CLAUDE.md."
  } >&2
  exit 2
fi

finish
