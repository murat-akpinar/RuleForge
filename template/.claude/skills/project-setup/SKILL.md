---
name: project-setup
description: Performs the initial setup of an empty project - discovery, infrastructure decisions, skeleton and todo list. Run while docs/PROJECT.md is not filled in or the repo has no commit yet. No application code is written.
---

# Project setup

This skill makes the project **ready to code**. It writes no application code, not even a hello-world. Code comes later, box by box from `docs/todo.md`.

Order: discovery → decisions → skeleton → todo → first commit. Get the user's approval at the end of every phase; don't move on without it.

## 0. Pre-check
- If the directory holds files other than the template, stop and ask: is this an empty project?
- Check that `git config user.name` and `git config user.email` are set. If not, stop and ask; never invent an identity.
- Check the tools: `git cliff --version`. If it fails, stop and give the install command (git-cliff: `winget install orhun.git-cliff` on Windows, `brew install git-cliff` on macOS, `cargo install git-cliff` elsewhere). On Windows a new terminal is needed afterwards for PATH.
- Run git, project and curl commands with the Bash tool (Git Bash on Windows); the commands in this template are bash.
- If this folder has no `.git` of its own, `git init -b main`. Don't rely on `git rev-parse`: it also succeeds inside a parent folder's repo. If a repo exists and the branch is `master`, `git branch -M main`.
- Setup may be resumed after `/clear` or `/compact`: check which steps' outputs already exist (`docs/PROJECT.md` filled, `docs/decisions/`, the skeleton, `docs/todo.md`, a commit) and continue at the first missing one.

## 1. Discovery
Ask the user one at a time and collect the answers:
- Which language for `docs/`, commit descriptions and status summaries? (Default: English.) Write the answer into the **Language** section of `CLAUDE.md`, replacing the placeholder, translate the labels of the summary format in the **Workflow** section into it, and use that language from here on.
- What are we building, who will use it, what is the core flow?
- What type is it? **service** (web app, API, worker), **local** (CLI, TUI, library, desktop) or **scripts** (shell, Ansible, Jenkins, Terraform). More than one is fine. Write it on the `Type:` line of `docs/PROJECT.md`, then read `types/<type>/guide.md` next to this file for each and do what it says at the step it names; run its **Check** now. A type added later is set up the same way.
- What is in v1 scope? More importantly: what is deliberately **not** in v1?
- For each core flow: what will we observe when it works? ("After login the user lands on the dashboard.") Keep asking until every flow has one; this is where acceptance criteria come from.
- Who can reach it, what input is not trusted, and what is the worst thing that could happen? Propose answers from what you know so far and let the user correct them; they go under **Trust and threats**.
- Do you keep a notes folder outside this project, shared across projects (lessons, snippets)? If yes, ask for its path, then ask whether it is backed up and where; if no, skip.
- Is there source material? If so, ask them to put it in `tmp/` and fill in `tmp/README.md` themselves. `tmp/` is read-only: you read files there but never change them.

Write the answers to `docs/PROJECT.md` and get it approved.

If a notes folder path was given: check it exists and is a directory, then expand it to an absolute path and merge it into `.claude/settings.local.json` under `permissions.additionalDirectories` (create the file if missing, keep other keys; it is gitignored, so the path stays personal). Write to `CLAUDE.local.md` (also gitignored): the path, "start at `<path>/index.md`, then the project's own `index.md`, when starting a problem that may have been solved in another project; at the end of a box, if it taught something that took more than one try to find, can't be read from this project's code or docs, will matter in another project and won't go stale soon, offer one note in one line of the summary; write it, plus its line in the project's `index.md`, only after I say yes or when I ask for it; never write secrets there". If a backup place was given, add it too: "after adding a note, remind me to back up; never push or copy it yourself". Tell the user it takes effect in the next session.

## 2. Decisions
Propose decisions one at a time, with reasoning, and get approval. Each approved decision is written to `docs/decisions/NNN-topic.md` (template: `docs/decisions/000-template.md`).

Order, adding what each type guide lists under **Decisions**:
1. **Components.** No component without a reason.
2. **Stack.** Language, framework and version for each component. Prefer the simplest option the user knows that fits the project.
3. **Architecture.** Layers, module boundaries, error format.
4. **Data.** What is stored, where and for how long. Skip if nothing is.
5. **Dev loop.** The build, run, test and lint commands and where they run.

Write the build/run, test, format and lint commands into the **Commands** section of `CLAUDE.md`; no `<filled in during setup>` placeholders may remain there. The Test command runs every test in the project, not a subset: it is what shows that a new box broke an old feature. Fill in the **Components** table and the **Decisions** list in `docs/PROJECT.md`. Also fill the `case` block in `.claude/hooks/format-file.sh` with one line per file type, using the same formatter as the Commands section; it must run on the host, so if the formatter lives only in a container, leave the block empty.

If the project has a deploy or publish command, add it to `permissions.ask` in `.claude/settings.json` as `Bash(<command>*)`, and the same with `PowerShell(...)`: the rule in **Limits** is only text, this one is enforced.

Each command stays on its own line in the form ``- Test: `<command>` `` with nothing after the closing backtick: `check-commit.sh` and `verify-on-stop.sh` read the Test line that way and skip the tests without a message if it doesn't match.

## 3. Skeleton
Add the stack's build output and dependency directories (`target/`, `node_modules/`, `dist/`…) to `.gitignore` first: every commit is `git add -A`.

Then generate what each type guide lists under **Skeleton**, according to the decisions and without application code, and apply its **Copy** and **Add to `CLAUDE.md`** parts.

## 4. todo.md
Have the `architect` agent draft the phases from `docs/PROJECT.md` and `docs/decisions/`, then send the draft to the `plan-reviewer` agent. If it returns FIX, send the findings back to `architect` once; if the revision still fails, show the user both. The draft must satisfy:
- Every box fits in one session and one commit, and has a measurable acceptance criterion derived from the flow's "works when" in `docs/PROJECT.md`.
- A box that depends on or feeds other boxes has `Uses:` and `Produces:` lines with exact names and signatures.
- The first box of Phase 1 is the **First box** of the type guide (one per type, when there are several); the guides' closure lines go into every closure box, and their **With a db** part applies when there is a db.
- Every box has `Run:` and `Agents:` lines (model, effort, who checks it).
- **The last box of every phase is the security and test closure.** Copy the closure template in `docs/todo.md`, add the type guides' closure lines and fill in the commands for this project's stack. This box cannot be skipped; the next phase doesn't start until the closure passes.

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
