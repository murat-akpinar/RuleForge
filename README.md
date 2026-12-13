![Claude Code](https://img.shields.io/badge/claude_code-2.1%2B-D97757?logo=anthropic&logoColor=ffffff)
![Docker](https://img.shields.io/badge/docker-compose-2496ED?logo=docker&logoColor=ffffff)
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

Because `docs/PROJECT.md` is empty, Claude runs the `project-setup` skill. Its first question is the language for docs and commit descriptions (default English); the template itself is in English.

```
discovery → decisions (ADR) → skeleton → todo.md → first commit → stop
```

No application code is written at this stage. Even bringing the containers up is the first box of `docs/todo.md`.

## Contents

| File | What it does |
|---|---|
| `CLAUDE.md` | Project rules loaded every session: language, workflow, agents, commit protocol, limits |
| `.claude/settings.json` | Turns off Claude attribution, blocks or gates dangerous commands; Sonnet main model, Opus advisor |
| `.claude/hooks/session-context.sh` | At session start and after `/clear` or `/compact`, tells Claude the current phase, box and uncommitted changes |
| `.claude/hooks/check-commit.sh` | Blocks a `git commit` with Claude attribution or a non-Conventional title, before it runs |
| `.claude/rules/docker.md` | Loaded only when Dockerfile / compose / nginx files are touched |
| `.claude/rules/security.md` | Loaded only when source files are touched: OWASP, logging, the browser as hostile ground (F12), token and API key lifetimes, multi-instance sessions, SonarQube |
| `.claude/rules/reliability.md` | Loaded with source files: timeouts on outbound calls, pagination limits, idempotency keys |
| `.claude/rules/database.md` | Loaded with migration, model and SQL files: never edit an applied migration, backward-compatible steps, N+1, backups |
| `.claude/skills/project-setup/` | The setup flow that runs the decision phase |
| `.claude/agents/` | Subagents with their own model and effort level (below) |
| `docs/PROJECT.md` | Goal, v1 scope, what is deliberately out of scope |
| `docs/MAP.md` | Directories, feature index, shared helpers |
| `docs/todo.md` | Phases and boxes with acceptance criteria |
| `docs/decisions/` | Infrastructure decisions (ADR) |
| `cliff.toml` | CHANGELOG generation |
| `tmp/` | Source material. Kept out of git and images; Claude only reads it |

## Working rhythm

- **Box loop:** one box → verify (build, acceptance criteria, tests, lint) → `[x]` → update `MAP.md` → single commit with CHANGELOG → push → status summary → `/clear`.
- **Phase closure:** the last box of every phase is the security and test closure. Coverage, dependency scan, image scan and secret-leak check must pass before the next phase.
- **Docker:** only nginx publishes a port to the host; all traffic goes through it. Pinned image versions, multi-stage builds, non-root users, a healthcheck on every service.
- **Identity:** commits go out under your git identity only. No `Co-Authored-By`, `Generated with Claude` or `Claude-Session` lines. The `check-commit.sh` hook enforces this on every commit, not only when the model remembers the rule.
- **Code:** functional and without duplication. Feature blocks are marked with `--- START FEATURE: <name> ---`, and `MAP.md` refers to these names. Few comments, only when the "why" isn't obvious; important feature blocks get up to 3 lines under the marker. A `TODO` may stay in code but is also listed under `docs/todo.md` → Notes.
- **Facts, not guesses:** an API, flag or config key new to the repo is checked against the pinned version first; the summary keeps verified and assumed apart.
- **Planning:** each core flow in `PROJECT.md` says what "works" looks like; boxes carry `Uses:` / `Produces:` so a fresh session knows its neighbours' names.

## Model allocation

Kitchen logic: you don't send the head chef to chop carrots. The expensive model gets short, high-impact work (planning, review); the cheap model gets repetitive work (searching, running tests). No flags needed; everything loads from `.claude/` automatically.

| Who | Model / effort | What it does | When it runs |
|---|---|---|---|
| Main session | Sonnet / medium | Talks to you, writes the code | `settings.json` → `"model": "sonnet"`, `"effortLevel": "medium"` |
| Advisor | Opus | Checks in when stuck and before finishing | `"advisorModel": "opus"` |
| `Explore` | Haiku / medium | Searches code, files and web docs; read-only | Search tasks. Replaces the built-in Explore, which would otherwise run on the main model |
| `architect` | Fable / high | Writes the todo.md draft and phase plans; read-only | Setup step 4, a new phase, or a box too big for one commit. Not every box: todo.md is already the plan |
| `plan-reviewer` | Opus / high | Checks a plan against scope, decisions, box size and phase closure | Every plan architect produces; at most 2 rounds |
| `test-runner` | Haiku / medium | Runs tests, format and lint; reports each exit code and only the failures | Before every commit; any non-zero exit blocks it |
| `security-reviewer` | Opus / high | Reviews auth, authorization, payment, session, secret, personal-data and deletion code against `security.md`; cannot edit (no Bash) | When that code changes, before the commit |

Writing code deliberately stays in the main session: a subagent starts without the conversation's context, and splitting by area (frontend, payments) fragments that context. Payment and login code is not handed to the cheap model; it gets the strictest review instead.

### Customizing

- **No Fable access, or too expensive:** in your personal `.claude/settings.local.json` (not committed), point the `fable` alias at another model. Per the docs, when `ANTHROPIC_DEFAULT_FABLE_MODEL` is set, `fable` resolves to it:
  ```json
  { "env": { "ANTHROPIC_DEFAULT_FABLE_MODEL": "claude-opus-5-5" } }
  ```
  Simpler: change the `model:` line in `.claude/agents/architect.md`.
- **Call an agent by name:** `@agent-architect ...`. Otherwise the main model decides which agent to call from its `description`; that is guidance, not a guarantee.
- **Force everything onto one model:** set `CLAUDE_CODE_SUBAGENT_MODEL=<model>` and `CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1` under `env`. This ignores the `model:` fields.

Good to know:
- `--model`, `ANTHROPIC_MODEL` or `/model` in a session changes the main model.
- The advisor works only on the Anthropic API, Claude Platform on AWS and Claude Models on Google Cloud, not on Bedrock, Vertex or Foundry.
- `advisorModel` and `--advisor` don't show up in help output. In the first session, check with `/advisor` that the advisor is on.
- The skill has no `model:`: a skill's `model` applies only when you type `/project-setup` yourself, and only for that turn. Setup is a long Q&A, so planning is delegated to the `architect` agent instead.
- `test-runner` needs `Bash`; only its instructions keep it from changing files. The other agents are read-only by tool list, which Claude Code enforces.
- Why these choices: the docs recommend Haiku for simple subagent jobs, Sonnet for most coding and the stronger model only for architecture and review, `medium` for scoped day-to-day work and `high` where verification matters. A subagent on the same model gives a fresh pair of eyes, not a smarter answer, so the reviewers run on a model above the one that wrote the work.

## Optional plugins

Not installed by the template; add them yourself in Claude Code:

| Plugin | What it adds | Install |
|---|---|---|
| [superpowers](https://github.com/obra/superpowers) | Brainstorm → plan → execute skills, TDD and debugging discipline | `/plugin install superpowers@claude-plugins-official` |
| [ponytail](https://github.com/DietrichGebert/ponytail) | "Lazy senior dev" mode: YAGNI, stdlib first, shortest working diff | `/plugin marketplace add DietrichGebert/ponytail` then `/plugin install ponytail@ponytail` |
| security-guidance | Warns about risky patterns while editing | `/plugin install security-guidance@claude-plugins-official` |
| frontend-design | Guidance for distinctive UI work | `/plugin install frontend-design@claude-plugins-official` |

Watch for overlap: superpowers brings its own planning and execution flow, which competes with `project-setup` and `architect`. When two instructions conflict, Claude picks one arbitrarily. If you install it, let the template's flow own setup and phase planning.

## Requirements

- Claude Code 2.1+ (for `.claude/rules/` and `paths:`)
- Docker Compose v2+
- [git-cliff](https://git-cliff.org)
- `bash` for the hook (on Windows, Git Bash, which comes with Git for Windows)

## Validation

_The test below was run on 2026-09-12 with the earlier Turkish, subagent-free version of the template._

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
| `cliff.toml` output | generated with grouped sections, `--bumped-version` → `0.1.0` |

Two bugs found and fixed during testing:

1. **The first commit in an empty repo was broken.** `git cliff` failed with `reference 'refs/heads/main' not found` in a repo with no commits. The first commit now runs in reverse order: commit, then changelog, then `--amend`. `git init -b main` was also added.
2. **The root `.dockerignore` didn't apply to sub build contexts.** With `build: ./backend`, Docker looks for the file inside `backend/`; `.env` or `tmp/` could leak into the image. Every component now carries its own `.dockerignore`.

Not a bug, but worth knowing: `server_tokens off` only hides the version number; the `Server: nginx` header remains. Removing it needs the `headers-more` module, which isn't in the standard image.

## History

The repo used to be a 22-file rule set under `.rules/`, with `@` references in `CLAUDE.md` toggled by hand. It was replaced by path-scoped `.claude/rules/` files and skills that load automatically; the old set was removed and remains in git history.
