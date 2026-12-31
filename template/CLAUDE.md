# Project Rules

## At session start
1. The `session-context.sh` hook has already printed the current box and any uncommitted changes. Read `docs/MAP.md`; open `docs/PROJECT.md`, `docs/decisions/` or `tmp/README.md` only when the box needs them.
2. If `docs/PROJECT.md` is not filled in or the repo has no commit yet, setup is not finished: run the `project-setup` skill, continue at its first step whose output is missing, and do not write application code.
3. Otherwise continue from the first unchecked box in `docs/todo.md`. Its `Run:` line is the model and effort for this session; if it names a stronger model than the one you run on (haiku < sonnet < opus < fable), tell me which model and effort to switch to and wait.

## Language
- Code, identifiers and feature marker names are in English.
- `docs/`, commit descriptions and status summaries: `<filled in during setup, default English>`.
- Commit titles follow Conventional Commits: `feat` `fix` `docs` `chore` `refactor` `test` `perf`.

## Order of work
Decision → skeleton → todo → code. If an infrastructure decision is needed (database, framework, authentication, queue, external service), ask first; write the decision to `docs/decisions/NNN-topic.md` and add it to the **Decisions** list in `docs/PROJECT.md`, then implement it. If a decision changes, the old file is not edited apart from its Status line; a new decision file saying "supersedes NNN" is written.

If what I ask contradicts a decision record or `docs/PROJECT.md`, don't follow it silently; I may have forgotten the rule. Stop the part in conflict, tell me what the file says and what would change, and wait. If the rule changes, the superseding decision is written and every other doc that states the old rule is updated in the same commit.

## Commands
- Build / run: `<filled in during setup>`
- Test: `<filled in during setup>`
- Format + lint: `<filled in during setup>`
- A server, watcher or `logs -f` never runs in the foreground of a Bash call: the call doesn't return and the box stalls. Start it detached (or `run_in_background`) and read its logs.
- Run git and project commands with the Bash tool (Git Bash on Windows); they are written for bash.

## Code style
- Write functionally: small, pure functions. Side effects (I/O, DB, HTTP) are gathered at the edges.
- A file or module is created only when the project needs it, not up front.
- Reuse before writing: check the **Shared helpers** section of `docs/MAP.md`; if something already does the job, use it. A block needed a third time becomes a shared helper.
- Few comments. Write one only when **why** the code is the way it is isn't obvious. No comments that restate the code, no section banners, no docstrings that repeat the signature.
- Feature blocks are marked; the name is English and kebab-case, spelled exactly as in `docs/MAP.md`. For an important block (auth, payments, data deletion, a non-obvious algorithm), up to 3 lines under the START marker say why it exists and what must not break:
  ```
  // --- START FEATURE: delete-project ---
  // Irreversible: runs only with the typed project name as confirmation.
  // --- END FEATURE: delete-project ---
  ```
- `// TODO: <note>` is allowed where something must be revisited. The phase closure lists them with grep; each is either done or turned into a box.
- Detailed rules live in `.claude/rules/` and load by themselves when a matching file is read, written or edited.

## Facts, not guesses
- Don't describe what a file, function or config contains without having read it in this session; cite `file:line`.
- Before using a library API, CLI flag or config key that this repo doesn't use yet, confirm it exists in the pinned version (lock file, then the package's docs or source; `Explore` only when you don't know where to look). If it can't be confirmed, say so instead of guessing.
- The summary keeps verified and assumed apart: **Verification** lists only commands run in this session with their result; anything not checked is named as an assumption.

## Dependencies
- Ask before adding a new package. If a few lines of code do the same job, no package is added.
- Versions are pinned, lock files are committed.

## docs/MAP.md
Three sections: **Directories**, **Feature index**, **Shared helpers**. It is read in every session, so it stays short: one line per directory with its purpose in a few words, no file or function lists (`git ls-files` and grep find those). Updated in the same commit when a directory, a feature marker or a shared helper is added, moved or removed.

## Agents
Defined in `.claude/agents/`. Do targeted lookups (a known file, a known symbol, one grep) yourself; every spawn costs time and tokens. Implementation is never delegated. Each box's `Agents:` line is the minimum that runs for it; the triggers below still apply when the work turns out to touch more: `∥` means spawn them in one message, `→` means in that order; a `model/effort` written after an agent overrides its default for that call.
- `Explore`: open-ended searches across many files or web docs, when you don't know where to look. Runs on Haiku.
- `architect` → `plan-reviewer`: only for the todo.md draft in setup, the boxes of a new phase, or splitting a box that turned out too big for one commit. A normal box is already planned in `docs/todo.md`; don't re-plan it. If plan-reviewer returns FIX, send the findings back to architect once; if the revision still fails, show me both.
- `test-runner`: before every box commit (the setup skeleton commit has no tests yet). The result is the exit codes it reports: any non-zero means no commit.
- `security-reviewer`: after changing secret handling, authentication, authorization, session, token or payment code, destructive or remote writes, or outside text reaching a shell, a file path or the screen, before the commit; and once at phase closure over the whole phase, which also covers personal data and deletion. Pass it the changed and new files (`git status --porcelain`); at phase closure, the file list from the closure box in `docs/todo.md`.

## Workflow (for every box)
Where an installed plugin's instructions disagree with this file or `.claude/rules/` (how many tests, planning, commits, summary format), these rules win.

1. Take one box and do only that. A box that changes behaviour starts with a failing test (`.claude/rules/testing.md`). Before calling it done, sort every suggestion and every unverified item (try it first if it can be tried) into one of four; none is left as a loose list:
   - quality of this box's own diff, needing no decision: fix it now and re-run the checks;
   - needs my decision (behaviour, screen text, anything outside `docs/PROJECT.md` scope): ask me before the commit;
   - another box's work: add it to `docs/todo.md` as a box in the same format, in the phase it belongs to and above that phase's closure box;
   - not worth doing (no realistic way to reach it in real use, and no security or data-loss effect): drop it and name it in one line of the summary.
   What can't be tried here is still named as an assumption under **Verification**.
2. Verify: build works, acceptance criteria met, `test-runner` reports exit 0 for tests, format and lint. If any one fails, no commit; `check-commit.sh` runs the Test command again at the commit and blocks it when red. Never weaken, skip or delete a test to make it pass; if the test itself is wrong, say why and ask me. Changing what a test from an earlier box expects, or deleting one, always needs my approval before the commit, also when this box changes that behaviour on purpose: show the old and new expectation and why. The same goes for checks: a lint config change or a new suppression (`# noqa`, `eslint-disable`), test skip (`it.skip`, `#[ignore]`) or coverage/scanner exclusion needs my approval, which `guard-checks.sh` asks for; fix the code instead.
3. Review, once verify passes and only for a box that changes source: run the built-in `code-review` skill (not a plugin's skill of the same name) over the box's diff, then compare the diff with the box's text and Acceptance lines yourself: something missing, or added without being asked for, is a finding too. Sort the findings as in step 1 and fix the ones that belong to this box, each behaviour finding starting with a failing test (`testing.md`); verify again, then run `touch .reviewed` as its own command. `check-commit.sh` blocks a `feat`/`fix`/`refactor`/`perf` commit while a changed source file is newer than that file.
4. Mark the box `[x]`, update `docs/MAP.md`. Check:
   `git grep --untracked -n "START FEATURE:" -- . ':!.claude' ':!docs' ':!CLAUDE.md' ':!CHANGELOG.md'`
   every name in the output must appear in MAP.
   If `CLAUDE.local.md` names a notes folder, follow its rule for writing a note now, before the commit.
5. Commit and push. A `fix` commit gets a one-line body with the cause (`-m "fix: …" -m "Cause: …"`), so the history says why, not only what:
   ```
   git add -A
   git cliff --with-commit "feat: short description" -o CHANGELOG.md
   git add CHANGELOG.md
   git commit -m "feat: short description"
   git push
   ```
6. Identity: my git identity only. No `Co-Authored-By`, `Generated with Claude` or `Claude-Session` lines. The `.claude/hooks/check-commit.sh` hook blocks such commits and non-Conventional titles; if it blocks, fix the message, don't work around the hook.
7. If push fails, don't try force; report the error.
8. Summary in this format:
   ```
   **Done:** ...
   **Changed files:** ...
   **Verification:** <command> → <result>
   **Riskiest:** <the change hardest to undo if wrong, and what checked it; "none" if a revert undoes it all>
   **Handled:** <fixed now, or turned into `docs/todo.md` boxes>
   **Asked:** <decisions put to me before the commit, with my answer>
   **Next box:** ...

   ✅ Box done — commit and git-cliff done; <pushed | not pushed: why>. You can /clear.
   ```

## End of phase
The last box of every phase is the security and test closure; it cannot be skipped, and the next phase does not start before it passes. Its commit title is `chore: close phase N`; the next closure's scans start at that commit. No tag is created at a phase end.

Besides its gates, the closure re-checks the phase's work: run the `close-phase` skill before the closure commit.

## Release
Only when I say the project is complete, or ask for a release; never on your own, and never in an unattended run. Then follow the `release` skill; the version is never made up.

## When stuck
If the same acceptance criterion, test or error is still red after two fixes, stop: write what you tried, the error, what you don't know yet and how you would split the box, and ask me. Don't start a third attempt on your own.

## Limits
- `tmp/` is read-only. It has no backup in git: no deleting, moving or overwriting. Reading is fine.
- `CHANGELOG.md` is generated by git-cliff; never edit it by hand.
- `.env` is not read. Variable names are in `.env.example`.
- Do not run without my approval: `git clean`, discarding uncommitted changes (`git restore`, `git checkout <path>` with or without `--`, `git checkout -f`, `git switch --discard-changes`), recursive deletes (`rm -r`, `Remove-Item -Recurse`).
- Ask before anything that takes effect outside this repo and my machine, unless I asked for that exact action: sending email or messages to real people, deploying or publishing, changing or deleting remote data, spending money. The commit and push of a box need no question.
- Never, under any circumstances: `git push --force`, `git reset --hard`.
