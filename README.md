<p align="center"><img src="img/logo.png" alt="RuleForge" width="720"></p>

![Claude Code](https://img.shields.io/badge/claude_code-2.1.295%2B-D97757?logo=anthropic&logoColor=ffffff)
![git-cliff](https://img.shields.io/badge/changelog-git--cliff-000000)

# RuleForge

🇬🇧 English · 🇹🇷 [Türkçe](README_TR.md)

A template you copy into an empty directory to start a project with Claude Code. The idea: **decisions first, then the skeleton, code last.**

## Usage

```bash
git clone https://github.com/murat-akpinar/RuleForge.git
mkdir -p ~/my-new-project
cp -r RuleForge/template/. ~/my-new-project/
cd ~/my-new-project && claude
```

Windows PowerShell (`cp` there is `Copy-Item`, which nests the folder, and PowerShell 5.1 has no `&&`):

```powershell
git clone https://github.com/murat-akpinar/RuleForge.git
New-Item -ItemType Directory -Force $HOME\my-new-project | Out-Null
Copy-Item -Recurse -Force RuleForge\template\* $HOME\my-new-project\
cd $HOME\my-new-project; claude
```

Because `docs/PROJECT.md` is empty, Claude runs the `project-setup` skill. Its first question is the language for docs and commit descriptions (default English); the template itself is in English. It also asks whether you keep a notes folder shared across projects and, if so, connects it to Claude for this project only (`.claude/settings.local.json`, not committed). At the end of a box Claude writes a note there only when the box taught something reusable in another project.

```
discovery → decisions (ADR) → skeleton → todo.md → first commit → stop
```

No application code is written at this stage. Even getting the project to build and run is the first box of `docs/todo.md`.

Setup also asks for the project's type. The core (workflow, hooks, agents, security and testing rules) is the same in every project; a type only adds to it. More than one can be chosen.

| Type | For | Adds |
|---|---|---|
| `service` | web app, API, worker | nginx + containers, `docker.md`, `web.md`, `ui.md` (with a frontend), `.env.example`, a `verify-flow` skill that drives each core flow end to end |
| `local` | CLI, TUI, library, desktop | the `tui-snapshot` skill for a terminal UI |
| `scripts` | shell, Ansible, Jenkins, Terraform | `scripts.md`: dry run, undo, disposable test target |

The type packs live in `.claude/skills/project-setup/types/` and stay after setup, so a type can be added later. Everything is in the repo, so on another computer a `git clone` is enough.

## Contents

| File | What it does |
|---|---|
| `CLAUDE.md` | Project rules loaded every session: language, workflow, agents, commit protocol, limits |
| `.claude/settings.json` | Turns off Claude attribution, blocks or gates dangerous commands; Sonnet main model |
| `.claude/hooks/session-context.sh` | At session start and after `/clear` or `/compact`, tells Claude the current phase, box and uncommitted changes |
| `.claude/hooks/check-commit.sh` | Blocks a `git commit` with Claude attribution or a non-Conventional title, before it runs; also a `feat`/`fix`/`refactor`/`perf` commit whose source changed after the box's review, and any commit that changes source while the Test command fails. Also blocks a force push and `git reset --hard` however they are spelled (a permission rule misses `git -C . push --force`). Asks you when the changes look like they hold a secret (password, token, API key), at every commit instead of only at phase closure |
| `.claude/hooks/guard-checks.sh` | Asks you before Claude changes an existing lint, format or type-check config, or adds a lint suppression (`# noqa`, `#[allow(`, `eslint-disable`…), a skipped test (`it.skip`, `#[ignore]`…) or a coverage or security scan exclusion, so a check isn't weakened to make it pass. Covers shell writes too (`sed -i`, `>>`, `Set-Content`) |
| `.claude/hooks/verify-on-stop.sh` | When Claude tries to finish a turn with uncommitted source changes, runs the Test command from `CLAUDE.md`; if it fails, Claude has to keep working. Blocks once, so a box that stays red ends in a report instead of a loop |
| `.claude/hooks/pre-compact.sh` | Before a compaction, tells the summary to keep the current box, its red checks and every fix already tried, so the two-fix limit still counts after `/compact` |
| `.claude/hooks/format-file.sh` | Formats each file right after Claude edits it, using the formatter chosen at setup |
| `.claude/skills/project-setup/types/` | The type packs (table above) |
| `.claude/rules/security.md` | Loaded only when source files are touched: OWASP, secrets, logging, input validation, SonarQube |
| `.claude/rules/reliability.md` | Loaded with source files: timeouts and capped retries on outbound calls |
| `.claude/rules/testing.md` | Loaded with source files: a valid failing test before the code, expected values and mocks taken from an independent source, covering every use of shared code before changing it, finding a bug's cause before fixing it, edge paths, refusal tests with valid input, parity with a reference tool, exit paths, measured performance work |
| `.claude/rules/state.md` | Loaded with source files: which transitions reset a state field, stale background work, selection by identity |
| `.claude/rules/database.md` | Loaded with migration, model and SQL files: never edit an applied migration, backward-compatible steps, N+1, constraints over checks, tests on the real engine, backups |
| `.claude/skills/project-setup/` | The setup flow that runs the decision phase |
| `.claude/skills/close-phase/` | The re-check of a whole phase at its closure box; loaded only then, not in every session |
| `.claude/skills/release/` | The tag and CHANGELOG steps of a release; loaded only when you ask for one |
| `.claude/agents/` | Subagents with their own model and effort level (below) |
| `docs/PROJECT.md` | Goal, v1 scope, what is deliberately out of scope, who and what is trusted |
| `docs/MAP.md` | Directories (one line each, read in every session), feature index, shared helpers |
| `docs/todo.md` | Phases and boxes with acceptance criteria; each box names its model/effort (`Run:`) and its checking agents (`Agents:`), chosen by `architect` |
| `docs/decisions/` | Infrastructure decisions (ADR) |
| `cliff.toml` | CHANGELOG generation |
| `tmp/` | Source material. Kept out of git and images; Claude only reads it |

## Working rhythm

- **Box loop:** one box → failing test first when behaviour changes → verify (build, acceptance criteria, tests, lint) → review of the diff, findings reproduced by a test → `[x]` → update `MAP.md` → single commit with CHANGELOG → push → status summary → `/clear`. If the same check is still red after two fixes, Claude stops and reports instead of trying for hours.
- **Phase closure:** the last box of every phase is the security and test closure. Coverage, dependency scan, secret-leak check and the type's own checks (such as an image scan) must pass before the next phase. The closure also reviews the whole phase diff, and a kind of finding seen twice becomes a proposal for a mechanism (a lint setting, a type, a hook) instead of another rule line.
- **Docker (`service`):** only nginx publishes a port to the host; all traffic goes through it. Pinned image versions, multi-stage builds, non-root users, a healthcheck on every service.
- **Identity:** commits go out under your git identity only. No `Co-Authored-By`, `Generated with Claude` or `Claude-Session` lines. The `check-commit.sh` hook enforces this on every commit, not only when the model remembers the rule.
- **Code:** functional and without duplication. Feature blocks are marked with `--- START FEATURE: <name> ---`, and `MAP.md` refers to these names. Few comments, only when the "why" isn't obvious; important feature blocks get up to 3 lines under the marker. A `TODO` may stay in code; the phase closure lists them and each is done or becomes a box.
- **Facts, not guesses:** an API, flag or config key new to the repo is checked against the pinned version first; the summary keeps verified and assumed apart and names the change that is hardest to undo.
- **Planning:** each core flow in `PROJECT.md` says what "works" looks like; boxes carry `Uses:` / `Produces:` so a fresh session knows its neighbours' names. Boxes are vertical slices: one narrow behaviour through every layer, not one layer at a time.

## Model allocation

Kitchen logic: you don't send the head chef to chop carrots. The expensive model gets short, high-impact work (planning, review); the cheap model gets repetitive work (searching, running tests). No flags needed; everything loads from `.claude/` automatically.

| Who | Model / effort | What it does | When it runs |
|---|---|---|---|
| Main session | Sonnet / medium | Talks to you, writes the code | `settings.json` → `"model": "sonnet"`, `"effortLevel": "medium"` |
| `Explore` | Haiku / medium, ≤ 12 turns, no CLAUDE.md | Open-ended search across many files or web docs; read-only | Only when the location is unknown; the main session does targeted lookups itself. Replaces the built-in Explore, which runs on a larger model (Opus on subscription and Console accounts) |
| `architect` | Opus / high, ≤ 20 turns | Writes the todo.md draft and phase plans; read-only | Setup step 4, a new phase, or a box too big for one commit. Not every box: todo.md is already the plan |
| `plan-reviewer` | Sonnet / medium, ≤ 8 turns, no CLAUDE.md | Checks a plan against a fixed checklist: scope, decisions, box size, `Uses`/`Produces`, phase closure | Every plan architect produces; one revision round, then you decide |
| `test-runner` | Haiku / medium | Runs tests, format and lint; reports each exit code and only the failures | Before every commit; any non-zero exit blocks it |
| `security-reviewer` | Opus / high, ≤ 15 turns, no CLAUDE.md | Reviews code against `security.md` and the trust notes in `PROJECT.md`; cannot edit (no Bash) | Per box only for secret, auth, token and payment code, destructive operations and outside text; once over the whole phase at closure (also personal data and deletion) |

`maxTurns` caps how long an agent can run; at the cap it returns a partial result that can be resumed. `omitClaudeMd` starts an agent without CLAUDE.md (about 3k tokens per spawn); path-scoped rules still load when it reads matching files.

Writing code deliberately stays in the main session: a subagent starts without the conversation's context, and splitting by area (frontend, payments) fragments that context. Payment and login code is not handed to the cheap model; it gets the strictest review instead.

### Customizing

- **Stronger planner:** if you have Fable access and want it for planning, set `model: fable` in `.claude/agents/architect.md`. It is the most expensive tier, so the template defaults to Opus.
- **Call an agent by name:** `@agent-architect ...`. Otherwise the main model decides which agent to call from its `description`; that is guidance, not a guarantee.
- **Force everything onto one model:** set `CLAUDE_CODE_SUBAGENT_MODEL=<model>` and `CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1` under `env`. This ignores the `model:` fields.

Good to know:
- `--model`, `ANTHROPIC_MODEL` or `/model` in a session changes the main model.
- The skill has no `model:`: a skill's `model` applies only when you type `/project-setup` yourself, and only for that turn. Setup is a long Q&A, so planning is delegated to the `architect` agent instead.
- `test-runner` needs `Bash`; only its instructions keep it from changing files. The other agents are read-only by tool list, which Claude Code enforces.
- Why these choices: the docs recommend Haiku for simple subagent jobs, Sonnet for most coding and the stronger model only for architecture and review, `medium` for scoped day-to-day work and `high` where verification matters. A subagent on the same model gives a fresh pair of eyes, not a smarter answer, so `security-reviewer` runs on a model above the one that wrote the code. `plan-reviewer` only runs a mechanical checklist, so Sonnet is enough there.

## Built-in commands

These come with Claude Code; nothing to install.

| Command | When | What it does |
|---|---|---|
| `/code-review` | Before a commit or PR | Looks for bugs in the changed code; `--fix` applies the fixes. The template already runs it in every box that changes source |
| `/simplify` | After writing code | Simplifies the changed code and edits the files; doesn't look for bugs. Inside a box, run it before the review: a later source change needs a new review |
| `/security-review` | Before a commit or PR | Looks for vulnerabilities in the changed code. The template's own `security-reviewer` covers security-sensitive boxes and every phase closure |
| `/loop`, `/schedule` | Repeated work | `/loop 5m <command>` inside the session, `/schedule` in the cloud |
| `/init` | An existing project without a `CLAUDE.md` | Scans the repo and writes a `CLAUDE.md`. Not needed here: the template brings its own |

## Optional plugins

Not installed by the template; add them yourself in Claude Code:

| Plugin | What it adds | Install |
|---|---|---|
| [superpowers](https://github.com/obra/superpowers) | Brainstorm → plan → execute skills, TDD and debugging discipline | `/plugin install superpowers@claude-plugins-official` |
| [ponytail](https://github.com/DietrichGebert/ponytail) | "Lazy senior dev" mode: YAGNI, stdlib first, shortest working diff | `/plugin marketplace add DietrichGebert/ponytail` then `/plugin install ponytail@ponytail` |
| [caveman](https://github.com/JuliusBrussee/caveman) | Shorter answers to save tokens; changes how Claude talks, not the code it writes | `/plugin marketplace add JuliusBrussee/caveman` then `/plugin install caveman@caveman` |
| security-guidance | Warns about risky patterns while editing | `/plugin install security-guidance@claude-plugins-official` |
| frontend-design | Guidance for distinctive UI work | `/plugin install frontend-design@claude-plugins-official` |
| claude-security | Security scan of the whole repo or a diff, with suggested patches | `/plugin install claude-security@claude-plugins-official` |
| hookify | Turns "never do this" into a hook rule | `/plugin install hookify@claude-plugins-official` |
| mattpocock-skills | TDD, bug diagnosis and plan-grilling skills | `/plugin install mattpocock-skills@claude-plugins-official` |
| feature-dev | Guided flow for a large, multi-file feature | `/plugin install feature-dev@claude-plugins-official` |
| pr-review-toolkit | Specialised PR reviewers: silent failures, test coverage, type design | `/plugin install pr-review-toolkit@claude-plugins-official` |
| commit-commands | `/commit`, `/commit-push-pr`, `/clean_gone` | `/plugin install commit-commands@claude-plugins-official` |
| claude-md-management | Audits and updates `CLAUDE.md` files | `/plugin install claude-md-management@claude-plugins-official` |
| claude-code-setup | Suggests hooks, skills and plugins for a project | `/plugin install claude-code-setup@claude-plugins-official` |
| rust-analyzer-lsp | Rust errors and types visible to Claude; needs the `rust-analyzer` binary | `/plugin install rust-analyzer-lsp@claude-plugins-official` |
| gopls-lsp | The same for Go; needs the `gopls` binary | `/plugin install gopls-lsp@claude-plugins-official` |

Watch for overlap: superpowers brings its own planning and execution flow, which competes with `project-setup` and `architect`. ponytail asks for one small check where `testing.md` asks for more. `CLAUDE.md` says the template's rules win in such a conflict; without that line Claude would pick one arbitrarily. `feature-dev` plans features its own way too, and `/commit` skips the box's review, `MAP.md` and CHANGELOG steps: inside a box, follow the template's workflow. mattpocock-skills has its own `code-review`, which looks only at committed changes and spawns agents, while the template uses the built-in one before the commit; its `domain-modeling` keeps decisions in `docs/adr/`, the template in `docs/decisions/`. caveman also loads into subagents, so their reports may get shorter. superpowers' `subagent-driven-development` and `dispatching-parallel-agents` skills spawn agents per task, which leads to long waits and high token use; `settings.json` denies both. Skills of an enabled plugin also add their descriptions to each request, used or not (`/usage` shows the cost), and `skillOverrides` does not apply to plugin skills: disable the plugins you don't use in `/plugin`.

## Requirements

- Claude Code 2.1.295+ (for `onFailure` on the two guarding hooks: if one of them crashes or can't start, the call is blocked instead of let through)
- Type tools: Docker Compose v2+ (`service`), `tmux` (terminal UI), linters (`scripts`)
- [git-cliff](https://git-cliff.org)
- `bash` for the hook (on Windows, Git Bash, which comes with Git for Windows)

## Validation of the earlier version

_Run on 2026-09-12 with the earlier Turkish, subagent-free, hook-free version of the template. The file count and some flows have changed since; the Docker and nginx results still describe the same rules._

The template was copied into an empty directory and run end to end: backend (FastAPI) + db (PostgreSQL) + nginx, with the structure produced by the setup flow.

_Test environment: Docker 29.7.2 · Compose v5.5.1 · git-cliff 2.14.1 · Claude Code 2.1.267 · 2026-09-12_

| Check | Result |
|---|---|
| Copy, hidden files included | 14 files, complete |
| `.env` and `tmp/` stay out of git | no trace in history |
| `docker compose config --quiet` | clean |
| Startup order db → backend → nginx | came up in order via the healthcheck chain |
| `/api/health` through nginx | `200`, `{"status":"ok"}` |
| backend and db closed to the host | `:8000` and `:5432` unreachable, only the nginx port open |
| Non-root user | backend `app`, nginx `nginx` |
| Security headers | `nosniff`, `DENY`, `Referrer-Policy` present |
| Dev override: bind mount + hot reload | code changed, response updated without restart |
| `-f compose.yaml` (production-like) | override not loaded |
| Box flow: CHANGELOG + commit | single commit, correct identity, no Claude trace |
| `cliff.toml` output | generated with grouped sections, `--bumped-version` → `0.1.0` (now `v0.1.0`) |

Two bugs found and fixed during testing:

1. **The first commit in an empty repo was broken.** `git cliff` failed with `reference 'refs/heads/main' not found` in a repo with no commits. The first commit now runs in reverse order: commit, then changelog, then `--amend`. `git init -b main` was also added.
2. **The root `.dockerignore` didn't apply to sub build contexts.** With `build: ./backend`, Docker looks for the file inside `backend/`; `.env` or `tmp/` could leak into the image. Every component now carries its own `.dockerignore`.

Not a bug, but worth knowing: `server_tokens off` only hides the version number; the `Server: nginx` header remains. Removing it needs the `headers-more` module, which isn't in the standard image.

## History

The repo used to be a 22-file rule set under `.rules/`, with `@` references in `CLAUDE.md` toggled by hand. It was replaced by path-scoped `.claude/rules/` files and skills that load automatically; the old set was removed and remains in git history.
