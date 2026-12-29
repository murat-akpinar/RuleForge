#!/usr/bin/env bash
# Feeds tool-call JSON to the template's hooks the way Claude Code does (stdin)
# and checks the exit code and output. Runs in a throwaway git repo.
#   bash tests/hooks.sh
set -u
hooks="$(cd "$(dirname "$0")/../template/.claude/hooks" && pwd)"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$work" || exit 1
git init -q . && git config user.name t && git config user.email t@t
mkdir -p .claude src docs
echo 'x = 1' > src/app.py && echo '# d' > docs/a.md
git add -A && git commit -qm "chore: start"
export CLAUDE_PROJECT_DIR="$work"

pass=0 fail=0
check() { # name, expected (block|allow|ask), hook, json
  out=$(printf '%s' "$4" | bash "$hooks/$3" 2>&1); code=$?
  got=allow
  [ $code -eq 2 ] && got=block
  printf '%s' "$out" | grep -q '"permissionDecision":"ask"' && got=ask
  if [ "$got" = "$2" ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL: $1 (expected $2, got $got, exit $code)"; echo "  $out"; fi
}
bash_call() { printf '{"tool_name":"Bash","tool_input":{"command":"%s"}}' "$1"; }
edit_call() { printf '{"tool_name":"Edit","tool_input":{"file_path":"%s","old_string":"%s","new_string":"%s"}}' "$1" "$2" "$3"; }
write_call() { printf '{"tool_name":"Write","tool_input":{"file_path":"%s","content":"%s"}}' "$1" "$2"; }

# --- check-commit.sh: title and attribution (existing behaviour) ---
check "bad title" block check-commit.sh "$(bash_call 'git commit -m \"added stuff\"')"
check "attribution" block check-commit.sh "$(bash_call 'git commit -m \"docs: x\\n\\nCo-Authored-By: Claude <noreply@anthropic.com>\"')"
check "not a commit" allow check-commit.sh "$(bash_call 'git status')"

# --- check-commit.sh: force push and reset --hard ---
check "force push" block check-commit.sh "$(bash_call 'git push --force')"
check "force push behind -C" block check-commit.sh "$(bash_call 'git -C . push origin main --force-with-lease')"
check "short force flag" block check-commit.sh "$(bash_call 'git push -f origin main')"
check "forced refspec" block check-commit.sh "$(bash_call 'git push origin +main')"
check "reset --hard behind -C" block check-commit.sh "$(bash_call 'git -C . reset --hard HEAD~1')"
check "plain push" allow check-commit.sh "$(bash_call 'git push -u origin feature-f')"
check "push --follow-tags" allow check-commit.sh "$(bash_call 'git push --follow-tags')"
check "push, then rm -f on the next line" allow check-commit.sh "$(bash_call 'git push\\nrm -f out.txt')"
check "reset --soft" allow check-commit.sh "$(bash_call 'git reset --soft HEAD~1')"

# --- check-commit.sh: review gate ---
echo 'x = 2' > src/app.py
check "feat, source changed, no review" block check-commit.sh "$(bash_call 'git commit -m \"feat: x\"')"
check "docs commit is not gated" allow check-commit.sh "$(bash_call 'git commit -m \"docs: x\"')"
check "chore commit is not gated" allow check-commit.sh "$(bash_call 'git commit -m \"chore: x\"')"
check "touch inside the commit command" block check-commit.sh "$(bash_call 'touch .reviewed && git commit -m \"feat: x\"')"
sleep 1; touch .reviewed; sleep 1
check "feat after review" allow check-commit.sh "$(bash_call 'git commit -m \"feat: x\"')"
check "scoped fix after review" allow check-commit.sh "$(bash_call 'git commit -m \"fix(api): x\"')"
sleep 1; echo 'x = 3' > src/app.py
check "source edited after review" block check-commit.sh "$(bash_call 'git commit -m \"fix: x\"')"
sleep 1; touch .reviewed; sleep 1; echo 'y = 1' > src/new.py
check "new untracked file after review" block check-commit.sh "$(bash_call 'git add -A && git commit -m \"refactor: x\"')"
rm src/new.py; sleep 1; touch .reviewed; sleep 1; echo '# e' >> docs/a.md
check "only docs changed after review" allow check-commit.sh "$(bash_call 'git commit -m \"perf: x\"')"

# --- check-commit.sh: test gate ---
printf -- '- Test: `echo boom; false`\n' > CLAUDE.md
echo 'x = 4' > src/app.py; sleep 1; touch .reviewed; sleep 1
check "feat with failing tests" block check-commit.sh "$(bash_call 'git commit -m \"feat: x\"')"
check "test commit with failing tests" block check-commit.sh "$(bash_call 'git commit -m \"test: x\"')"
printf -- '- Test: `true`\n' > CLAUDE.md
check "feat with passing tests" allow check-commit.sh "$(bash_call 'git commit -m \"feat: x\"')"
printf -- '- Test: `<filled in during setup>`\n' > CLAUDE.md
check "test command not set up" allow check-commit.sh "$(bash_call 'git commit -m \"feat: x\"')"
rm CLAUDE.md

# --- guard-checks.sh: configs ---
echo '[lint]' > ruff.toml; echo '{}' > tsconfig.json
printf '[package]\nname = "a"\n\n[lints.clippy]\nall = "deny"\n' > Cargo.toml
check "edit existing ruff.toml" ask guard-checks.sh "$(edit_call "$work/ruff.toml" '[lint]' '[lint]\nignore = [\"E501\"]')"
check "edit existing tsconfig" ask guard-checks.sh "$(edit_call "$work/tsconfig.json" '{}' '{\"strict\": false}')"
check "create new eslint config" allow guard-checks.sh "$(write_call "$work/eslint.config.js" 'export default []')"
check "Cargo.toml lints section" ask guard-checks.sh "$(edit_call "$work/Cargo.toml" '[lints.clippy]\nall = \"deny\"' '[lints.clippy]\nall = \"warn\"')"
check "Cargo.toml dependency edit" allow guard-checks.sh "$(edit_call "$work/Cargo.toml" 'name = \"a\"' 'name = \"b\"')"
echo 'skip_list: []' > .ansible-lint
check "edit existing ansible-lint config" ask guard-checks.sh "$(edit_call "$work/.ansible-lint" 'skip_list: []' 'skip_list: [yaml]')"
check "add shellcheck disable" ask guard-checks.sh "$(write_call "$work/src/a.sh" '# shellcheck disable=SC2086\necho $x')"
# cygpath only exists in Git Bash/MSYS; elsewhere a backslash path is not a file.
if winpath=$(cygpath -w "$work/ruff.toml" 2>/dev/null); then
  check "Windows path" ask guard-checks.sh "$(edit_call "${winpath//\\/\\\\}" '[lint]' '[lint]\nx = 1')"
fi

# --- guard-checks.sh: suppressions ---
check "add noqa" ask guard-checks.sh "$(edit_call "$work/src/app.py" 'x = 3' 'x = 3  # noqa: E501')"
check "add rust allow" ask guard-checks.sh "$(edit_call "$work/src/lib.rs" 'fn a() {}' '#[allow(dead_code)]\nfn a() {}')"
check "add eslint-disable via Write" ask guard-checks.sh "$(write_call "$work/src/new.ts" '// eslint-disable-next-line\nconst a: any = 1')"
check "keep an existing noqa" allow guard-checks.sh "$(edit_call "$work/src/app.py" 'x = 3  # noqa\ny = 1' 'x = 3  # noqa\ny = 2')"
check "plain edit" allow guard-checks.sh "$(edit_call "$work/src/app.py" 'x = 3' 'x = 4')"
check "Read tool is ignored" allow guard-checks.sh '{"tool_name":"Read","tool_input":{"file_path":"ruff.toml"}}'

# --- guard-checks.sh: skipped tests, coverage and scanner exclusions ---
while IFS= read -r line; do
  check "add: $line" ask guard-checks.sh "$(edit_call "$work/src/t.x" 'a' "a\\n$line")"
done <<'LINES'
it.skip('x', f)
describe.only('x', f)
xit('x', f)
@pytest.mark.skipif(True)
pytest.skip('later')
@unittest.skip('later')
#[ignore]
#[ignore = 'slow']
t.Skip('later')
@Disabled
/* istanbul ignore next */
x = 1  # pragma: no cover
// nosemgrep
# gitleaks:allow
LINES
while IFS= read -r line; do
  check "not a skip: $line" allow guard-checks.sh "$(edit_call "$work/src/t.x" 'a' "a\\n$line")"
done <<'LINES'
items.iter().skip(1)
query.skip(10).limit(5)
split.skip(1)
sys.exit(1)
exit(0)
it('skips blank lines', f)
@DisabledReason
LINES
check "keep an existing skip" allow guard-checks.sh "$(edit_call "$work/src/t.js" "it.skip('x', f)\\na" "it.skip('x', f)\\nb")"
check "remove a skip" allow guard-checks.sh "$(edit_call "$work/src/t.js" "it.skip('x', f)" "it('x', f)")"
check "sed -i adds a skip" ask guard-checks.sh "$(bash_call "sed -i 's/it(/it.skip(/' src/t.js")"
check "run tests, name a skip" allow guard-checks.sh "$(bash_call "git grep -n 'it.skip('")"

# --- guard-checks.sh: shell writes ---
check "sed -i on ruff.toml" ask guard-checks.sh "$(bash_call "sed -i 's/E501//' ruff.toml")"
check "append to quoted tsconfig" ask guard-checks.sh "$(bash_call 'echo x >> \"tsconfig.json\"')"
check "echo noqa into source" ask guard-checks.sh "$(bash_call "echo 'x = 1  # noqa' >> src/app.py")"
check "pyproject lint section via shell" ask guard-checks.sh "$(bash_call "printf '[tool.ruff]\\\\nline-length = 200' >> pyproject.toml")"
check "PowerShell Set-Content on config" ask guard-checks.sh '{"tool_name":"PowerShell","tool_input":{"command":"Set-Content ruff.toml \"x\""}}'
check "read a config" allow guard-checks.sh "$(bash_call 'cat ruff.toml 2>/dev/null')"
check "run the linter" allow guard-checks.sh "$(bash_call 'ruff check --config ruff.toml src > out.txt')"
check "plain shell write" allow guard-checks.sh "$(bash_call 'echo hi > notes.txt')"

# --- check-commit.sh: secrets ---
sleep 1; touch .reviewed; sleep 1
echo 'API_KEY = "sk-live-abcdef123456"' > src/conf.py
check "secret in new file asks" ask check-commit.sh "$(bash_call 'git commit -m \"chore: x\"')"
check "no inline title still asks" ask check-commit.sh "$(bash_call 'git commit -F msg.txt')"
check "review block wins over secret ask" block check-commit.sh "$(bash_call 'git commit -m \"feat: x\"')"
echo 'API_KEY = os.environ["API_KEY"]' > src/conf.py
check "secret read from env" allow check-commit.sh "$(bash_call 'git commit -m \"chore: x\"')"
echo 'API_KEY=sk-live-abcdef123456' > .env.example
check ".env.example is not scanned" allow check-commit.sh "$(bash_call 'git commit -m \"chore: x\"')"
rm -f src/conf.py .env.example

# --- verify-on-stop.sh ---
stop_call='{"hook_event_name":"Stop","stop_hook_active":false}'
printf -- '- Test: `<filled in during setup>`\n' > CLAUDE.md
check "stop: test command not set up" allow verify-on-stop.sh "$stop_call"
printf -- '- Test: `echo boom; false`\n' > CLAUDE.md
check "stop: failing tests with source changes" block verify-on-stop.sh "$stop_call"
check "stop: already continuing" allow verify-on-stop.sh '{"hook_event_name":"Stop","stop_hook_active":true}'
printf -- '- Test: `true`\n' > CLAUDE.md
check "stop: passing tests" allow verify-on-stop.sh "$stop_call"
printf -- '- Test: `false`\n' > CLAUDE.md
git add -A && git commit -qm "chore: clean"
check "stop: no source changes" allow verify-on-stop.sh "$stop_call"
echo '# e' >> docs/a.md
check "stop: only docs changed" allow verify-on-stop.sh "$stop_call"

# --- pre-compact.sh ---
out=$(printf '{}' | bash "$hooks/pre-compact.sh"); code=$?
if [ $code -eq 0 ] && printf '%s' "$out" | grep -q 'current box'; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL: pre-compact (exit $code)"; fi

echo "hooks: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
