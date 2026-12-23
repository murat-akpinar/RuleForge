# Project Map

Bookmarks. Updated in the same commit whenever a file is added, moved or deleted, or a new feature marker is opened. Kept short.

## Directories
- `<src/...>` → <what it is for>

## Feature index
Counterparts of the `--- START FEATURE: <name> ---` markers in the code. To search:
`git grep --untracked -n "FEATURE: <name>" -- . ':!.claude' ':!docs' ':!CLAUDE.md'`

| Feature | Where |
|---|---|
| <user-login> | <src/auth/> |

## Shared helpers
Look here before writing something new. If something already does the job, don't write it again.

| What it does | Where |
|---|---|
| <request validation schema> | <src/common/validation> |
