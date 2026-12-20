#!/usr/bin/env bash
# PreToolUse hook on Edit|Write: asks the user before a check is weakened, the
# shortcut a model takes under pressure instead of fixing the code. Two cases:
#   - an existing lint, format or type-check config file is changed;
#   - an edit adds a lint suppression (#[allow(, eslint-disable, # noqa ...).
# Creating a config from scratch is not asked about. Works on the raw JSON with
# grep/sed, no jq (Git Bash on Windows). Prints an "ask" decision or nothing.

input=$(cat | tr -d '\r\n')

# Value of a JSON string field, still escaped (\n, \", \\ stay as they are).
field() { printf '%s' "$input" | sed -nE "s/.*\"$1\"[[:space:]]*:[[:space:]]*\"(([^\"\\\\]|\\\\.)*)\".*/\\1/p"; }

ask() {
  reason=$(printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g')
  printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"ask","permissionDecisionReason":"%s"}}\n' "$reason"
  exit 0
}

tool=$(field tool_name)
case "$tool" in Edit|Write) ;; *) exit 0 ;; esac
file=$(field file_path | sed 's/\\\\/\\/g')
[ -n "$file" ] || exit 0
name=${file##*[/\\]}

if [ "$tool" = Edit ]; then
  before=$(field old_string)
  after=$(field new_string)
else
  before=$([ -f "$file" ] && cat "$file" | tr -d '\r\n')
  after=$(field content)
fi

# Dedicated lint, format and type-check configs: any change to an existing one.
if [ -f "$file" ]; then
  case "$name" in
    .eslintrc|.eslintrc.*|eslint.config.*|.prettierrc|.prettierrc.*|prettier.config.*|biome.json|biome.jsonc|\
    .stylelintrc|.stylelintrc.*|stylelint.config.*|.markdownlint*|tsconfig*.json|\
    ruff.toml|.ruff.toml|.flake8|mypy.ini|.mypy.ini|.pylintrc|pylintrc|\
    clippy.toml|.clippy.toml|rustfmt.toml|.rustfmt.toml|deny.toml|\
    .golangci.yml|.golangci.yaml|.golangci.toml|.rubocop.yml|phpstan.neon|phpstan.neon.dist|\
    .editorconfig|.shellcheckrc|sonar-project.properties|.pre-commit-config.yaml)
      ask "$name is a lint, format or type-check config. Changing it can weaken a check instead of fixing the code. Approve only if you asked for this change." ;;
  esac
fi

# Shared manifests: only the part that configures the checks.
lint_sections='\[tool\.(ruff|mypy|pylint|black|isort|pyright|coverage)|\[(workspace\.)?lints|"eslintConfig"|"prettier"[[:space:]]*:|"jest"[[:space:]]*:[^}]*coverageThreshold'
case "$name" in
  pyproject.toml|setup.cfg|tox.ini|Cargo.toml|package.json)
    if printf '%s\n%s' "$before" "$after" | grep -qE "$lint_sections"; then
      [ "$tool" = Write ] && [ ! -f "$file" ] && exit 0
      ask "This edit touches the lint, type-check or coverage settings in $name. Approve only if you asked for this change."
    fi ;;
esac

# A suppression added by this edit (more of them after than before).
suppress='#!?\[(allow|expect)\(|eslint-disable|@ts-(ignore|nocheck|expect-error)|#[[:space:]]*noqa|#[[:space:]]*type:[[:space:]]*ignore|pylint:[[:space:]]*disable|//[[:space:]]*nolint|@SuppressWarnings|#pragma warning disable|NOSONAR|@phpstan-ignore|rubocop:disable|#[[:space:]]*nosec|biome-ignore'
count() { printf '%s' "$1" | grep -oE "$suppress" | wc -l | tr -d ' '; }
n_before=$(count "$before")
n_after=$(count "$after")
if [ "$n_after" -gt "$n_before" ]; then
  found=$(printf '%s' "$after" | grep -oE "$suppress" | sort -u | tr '\n' ' ')
  ask "This edit adds a lint suppression ($found) to $name. Approve only if the warning is wrong here; otherwise fix the code it points at."
fi

exit 0
