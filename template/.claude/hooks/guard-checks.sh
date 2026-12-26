#!/usr/bin/env bash
# PreToolUse hook on Edit|Write|Bash|PowerShell: asks the user before a check
# is weakened, the shortcut a model takes under pressure instead of fixing the
# code. Two cases:
#   - an existing lint, format or type-check config file is changed;
#   - an edit adds a suppression: lint (#[allow(, eslint-disable, # noqa ...), a
#     skipped or focused test, a coverage or security scanner exclusion.
# Creating a config from scratch is not asked about. A shell command is asked
# about when it writes (sed -i, >, >>, tee, Set-Content...) and names such a
# config or carries a suppression. Works on the raw JSON with grep/sed, no jq
# (Git Bash on Windows). Prints an "ask" decision or nothing.

input=$(cat | tr -d '\r\n')

# Value of a JSON string field, still escaped (\n, \", \\ stay as they are).
field() { printf '%s' "$input" | sed -nE "s/.*\"$1\"[[:space:]]*:[[:space:]]*\"(([^\"\\\\]|\\\\.)*)\".*/\\1/p"; }

ask() {
  reason=$(printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g')
  printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"ask","permissionDecisionReason":"%s"}}\n' "$reason"
  exit 0
}

# Dedicated lint, format and type-check configs (file name, whole match).
configs='\.eslintrc(\..*)?|eslint\.config\..*|\.prettierrc(\..*)?|prettier\.config\..*|biome\.jsonc?|\.stylelintrc(\..*)?|stylelint\.config\..*|\.markdownlint.*|tsconfig.*\.json|ruff\.toml|\.ruff\.toml|\.flake8|\.?mypy\.ini|\.?pylintrc|\.?clippy\.toml|\.?rustfmt\.toml|deny\.toml|\.golangci\.(yml|yaml|toml)|\.rubocop\.yml|phpstan\.neon(\.dist)?|\.editorconfig|\.shellcheckrc|\.ansible-lint|\.yamllint(\.ya?ml)?|sonar-project\.properties|\.pre-commit-config\.yaml'
manifests='pyproject\.toml|setup\.cfg|tox\.ini|Cargo\.toml|package\.json'
lint_sections='\[tool\.(ruff|mypy|pylint|black|isort|pyright|coverage)|\[(workspace\.)?lints|"eslintConfig"|"prettier"[[:space:]]*:|"jest"[[:space:]]*:[^}]*coverageThreshold'
suppress='#!?\[(allow|expect)\(|eslint-disable|@ts-(ignore|nocheck|expect-error)|#[[:space:]]*noqa|#[[:space:]]*type:[[:space:]]*ignore|pylint:[[:space:]]*disable|//[[:space:]]*nolint|@SuppressWarnings|#pragma warning disable|NOSONAR|@phpstan-ignore|rubocop:disable|shellcheck[[:space:]]+disable|#[[:space:]]*nosec|biome-ignore'
# Word start in raw JSON text, where a line break is the two characters \n.
start='(^|[^[:alnum:]_]|\\[nrt])'
suppress="$suppress|$start(it|test|describe|context|suite)\\.(skip|only|fixme)([^[:alnum:]_]|\$)|$start(xit|xtest|xdescribe)\\(|pytest\\.(mark\\.)?(skip|skipif|xfail)([^[:alnum:]_]|\$)|@(unittest\\.)?skip(If|Unless)?\\(|\\.skipTest\\(|markTestSkipped|#\\[ignore([^[:alnum:]_]|\$)|$start[tb]\\.Skip(f|Now)?\\(|@(Disabled|Ignore)([^[:alnum:]_]|\$)|\\((Fact|Theory)\\(Skip"
suppress="$suppress|(istanbul|c8|v8) ignore|pragma:[[:space:]]*no cover|Stryker disable|nosemgrep|gitleaks:allow"

tool=$(field tool_name)
case "$tool" in
  Edit|Write) ;;
  Bash|PowerShell)
    cmd=$(field command)
    writes='sed[[:space:]]+(-[a-zA-Z]*i|--in-place)|perl[[:space:]]+-[a-zA-Z]*i|(^|[^0-9&>])>>?[[:space:]]*[^&[:space:]]|(^|[[:space:]|])tee[[:space:]]|Set-Content|Add-Content|Out-File|(^|[[:space:];&|])(mv|cp|Copy-Item|Move-Item)[[:space:]]'
    printf '%s' "$cmd" | grep -qE "$writes" || exit 0
    # The config is the target of a redirect or tee, or is named in a command
    # that edits files in place.
    name_re="(^|[[:space:]/\\\"'])($configs)([[:space:]\\\"';|&]|$)"
    inplace='sed[[:space:]]+(-[a-zA-Z]*i|--in-place)|perl[[:space:]]+-[a-zA-Z]*i|Set-Content|Add-Content|Out-File|(^|[[:space:];&|])(mv|cp|Copy-Item|Move-Item)[[:space:]]'
    if printf '%s' "$cmd" | grep -qE "(>>?|tee([[:space:]]+-a)?)[[:space:]]*[\\\"']*([^[:space:]\\\"']*/)?($configs)([[:space:]\\\"';|&]|$)" ||
       { printf '%s' "$cmd" | grep -qE "$inplace" && printf '%s' "$cmd" | grep -qE "$name_re"; }; then
      ask "This command writes to a lint, format or type-check config. Changing it can weaken a check instead of fixing the code. Approve only if you asked for this change."
    fi
    if printf '%s' "$cmd" | grep -qE "$manifests" && printf '%s' "$cmd" | grep -qE "$lint_sections"; then
      ask "This command changes lint, type-check or coverage settings in a manifest. Approve only if you asked for this change."
    fi
    if printf '%s' "$cmd" | grep -qE "$suppress"; then
      found=$(printf '%s' "$cmd" | grep -oE "$suppress" | sed 's/^\\[nrt]//' | sort -u | tr '\n' ' ')
      ask "This command writes a suppression, a skipped test or a scan exclusion ($found). Approve only if the check is wrong here; otherwise fix the code it points at."
    fi
    exit 0 ;;
  *) exit 0 ;;
esac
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

# Any change to an existing dedicated config.
if [ -f "$file" ] && printf '%s' "$name" | grep -qxE "$configs"; then
  ask "$name is a lint, format or type-check config. Changing it can weaken a check instead of fixing the code. Approve only if you asked for this change."
fi

# Shared manifests: only the part that configures the checks.
case "$name" in
  pyproject.toml|setup.cfg|tox.ini|Cargo.toml|package.json)
    if printf '%s\n%s' "$before" "$after" | grep -qE "$lint_sections"; then
      [ "$tool" = Write ] && [ ! -f "$file" ] && exit 0
      ask "This edit touches the lint, type-check or coverage settings in $name. Approve only if you asked for this change."
    fi ;;
esac

# A suppression added by this edit (more of them after than before).
count() { printf '%s' "$1" | grep -oE "$suppress" | wc -l | tr -d ' '; }
n_before=$(count "$before")
n_after=$(count "$after")
if [ "$n_after" -gt "$n_before" ]; then
  found=$(printf '%s' "$after" | grep -oE "$suppress" | sed 's/^\\[nrt]//' | sort -u | tr '\n' ' ')
  ask "This edit adds a suppression, a skipped test or a scan exclusion ($found) to $name. Approve only if the check is wrong here; otherwise fix the code it points at."
fi

exit 0
