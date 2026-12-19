---
name: project-setup
description: Performs the initial setup of an empty project - discovery, infrastructure decisions, skeleton and todo list. Run while docs/PROJECT.md is not filled in. No application code is written.
---

# Project setup

This skill makes the project **ready to code**. It writes no application code, not even a hello-world. Code comes later, box by box from `docs/todo.md`.

Order: discovery → decisions → skeleton → todo → first commit. Get the user's approval at the end of every phase; don't move on without it.

## 0. Pre-check
- If the directory holds files other than the template, stop and ask: is this an empty project?
- Check that `git config user.name` and `git config user.email` are set. If not, stop and ask; never invent an identity.
- Check the tools: `git cliff --version` and `docker compose version`. If one fails, stop and give the install command (git-cliff: `winget install orhun.git-cliff` on Windows, `brew install git-cliff` on macOS, `cargo install git-cliff` elsewhere; Docker Desktop or Docker Engine with the compose plugin). On Windows a new terminal is needed afterwards for PATH.
- Run git, docker and curl commands with the Bash tool (Git Bash on Windows); the commands in this template are bash.
- If this folder has no `.git` of its own, `git init -b main`. Don't rely on `git rev-parse`: it also succeeds inside a parent folder's repo. If a repo exists and the branch is `master`, `git branch -M main`.
- Setup may be resumed after `/clear` or `/compact`: check which steps' outputs already exist (`docs/PROJECT.md` filled, `docs/decisions/`, `compose.yaml`, `docs/todo.md`, a commit) and continue at the first missing one.

## 1. Discovery
Ask the user one at a time and collect the answers:
- Which language for `docs/`, commit descriptions and status summaries? (Default: English.) Write the answer into the **Language** section of `CLAUDE.md`, replacing the placeholder, translate the labels of the summary format in the **Workflow** section into it, and use that language from here on.
- What are we building, who will use it, what is the core flow?
- What is in v1 scope? More importantly: what is deliberately **not** in v1?
- For each core flow: what will we observe when it works? ("After login the user lands on the dashboard.") Keep asking until every flow has one; this is where acceptance criteria come from.
- Do you keep a notes folder outside this project, shared across projects (lessons, snippets)? If yes, ask for its path, then ask whether it is backed up and where; if no, skip.
- Is there source material? If so, ask them to put it in `tmp/` and fill in `tmp/README.md` themselves. `tmp/` is read-only: you read files there but never change them.

Write the answers to `docs/PROJECT.md` and get it approved.

If a notes folder path was given: check it exists and is a directory, then expand it to an absolute path and merge it into `.claude/settings.local.json` under `permissions.additionalDirectories` (create the file if missing, keep other keys; it is gitignored, so the path stays personal). Write to `CLAUDE.local.md` (also gitignored): the path, "start at `<path>/index.md`, then the project's own `index.md`, when starting a problem that may have been solved in another project; at the end of a box (Workflow step 3), if it taught something that took more than one try to find, can't be read from this project's code or docs, will matter in another project and won't go stale soon, write one note there plus its line in the project's `index.md` and mention it in the summary; also whenever I ask; never write secrets there". If a backup place was given, add it too: "after adding a note, remind me to back up; never push or copy it yourself". Tell the user it takes effect in the next session.

## 2. Decisions
Propose decisions one at a time, with reasoning, and get approval. Each approved decision is written to `docs/decisions/NNN-topic.md` (template: `docs/decisions/000-template.md`).

Order:
1. **Components.** nginx always exists and is the single entry point. `backend`, `frontend`, `db`, `worker`, `cache` are added only if this project needs them. No component without a reason.
2. **Stack.** Language, framework and version for each component. Prefer the simplest option the user knows that fits the project.
3. **Architecture pattern.** Layers, module boundaries, API style, error format. Ask whether it will run on more than one instance; either way, decide where sessions, rate-limit counters and uploaded files live (see `.claude/rules/security.md` → Running on more than one instance).
4. **Data.** Database, schema approach, migration tool, which personal fields are stored and for how long. Skip this decision if there is no db component.
5. **Dev loop.** Which directory is bind-mounted in `compose.override.yaml`, how hot reload works, what the test and lint commands are.

Write the test, format and lint commands into the **Commands** section of `CLAUDE.md`; no `<filled in during setup>` placeholders may remain there. Fill in the **Components** table and the **Decisions** list in `docs/PROJECT.md`. Also fill the `case` block in `.claude/hooks/format-file.sh` with one line per file type, using the same formatter as the Commands section; it must run on the host, so if the formatter lives only in a container, leave the block empty.

## 3. Skeleton
Generate according to the decisions, without application code:
- A directory and Dockerfile for each component (multi-stage, pinned image version, non-root user).
- `nginx/Dockerfile` and `nginx/nginx.conf`: `nginxinc/nginx-unprivileged`, 8080 inside the container.
- `compose.yaml` and `compose.override.yaml`: only the nginx port on the host, healthchecks, `depends_on: condition: service_healthy`.
- `.env.example`: every required variable name. Don't create `.env` yourself; the user fills it in.
- A `.dockerignore` in every component directory (the root file does not apply to sub-contexts).
- Details are in `.claude/rules/docker.md`; follow it.

Verify: `docker compose config --quiet` must return without errors. Don't use the form that prints output; it shows env values.

## 4. todo.md
Have the `architect` agent draft the phases from `docs/PROJECT.md` and `docs/decisions/`, then send the draft to the `plan-reviewer` agent. If it returns FIX, send the findings back to `architect` once; if the revision still fails, show the user both. The draft must satisfy:
- Every box fits in one session and one commit, and has a measurable acceptance criterion derived from the flow's "works when" in `docs/PROJECT.md`.
- A box that depends on or feeds other boxes has `Uses:` and `Produces:` lines with exact names and signatures.
- The first box of Phase 1 is always: all services come up behind nginx and `/api/health` returns 200.
- If there is a db component: a destructive migration is its own box, and a backups box (schedule, retention, tested restore) comes before the first production deploy (`.claude/rules/database.md`).
- Every box has `Run:` and `Agents:` lines (model, effort, who checks it).
- **The last box of every phase is the security and test closure.** Copy the closure template in `docs/todo.md` and fill in the commands for this project's stack. This box cannot be skipped; the next phase doesn't start until the closure passes.

Show the reviewed draft to the user, take their corrections, then write it.

## 5. First commit
- Fill in `docs/MAP.md` according to the created directories.
- Ask for the remote address. If none is given, push is skipped; tell the user. If `gh` is installed and the user wants a new repo, `gh repo create <name> --private --source . --remote origin` creates and links it; otherwise `git remote add origin <url>`.
- Commit. git-cliff doesn't work in an empty repo (`reference 'refs/heads/main' not found`), so the first commit reverses the order: commit first, then changelog, then amend. For later boxes the normal order in `CLAUDE.md` applies.
  ```
  git add -A
  git commit -m "chore: project skeleton"
  git cliff -o CHANGELOG.md
  git add CHANGELOG.md
  git commit --amend --no-edit
  ```
- Identity check: `git log -1 --format='%an <%ae>'` must show the user's identity. (Claude attribution lines are blocked by the `check-commit.sh` hook.)
- If there is a remote, `git push -u origin main`.

Then stop and say: decisions and skeleton are ready, you can `/clear` and start with the first box.
