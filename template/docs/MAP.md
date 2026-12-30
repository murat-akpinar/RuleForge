# Project Map

Bookmarks, read in every session: one line per directory, no file or function lists. Updated in the same commit when a directory, a feature marker or a shared helper is added, moved or removed.

## Directories
- `<src/...>` → <what it is for>

## Feature index
Counterparts of the `--- START FEATURE: <name> ---` markers in the code. To search:
`git grep --untracked -n "FEATURE: <name>" -- . ':!.claude' ':!docs' ':!CLAUDE.md' ':!CHANGELOG.md'`

| Feature | Where |
|---|---|
| <user-login> | <src/auth/> |

## Shared helpers
Look here before writing something new. If something already does the job, don't write it again.

| What it does | Where |
|---|---|
| <request validation schema> | <src/common/validation> |
