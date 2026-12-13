# Project Map

Bookmarks. Updated in the same commit whenever a file is added, moved or deleted, or a new feature marker is opened. Kept short.

## Directories
- `nginx/nginx.conf` → routing rules, security headers
- `<backend/src/...>` → <what it is for>

## Feature index
Counterparts of the `--- START FEATURE: <name> ---` markers in the code. To search:
`grep -rn "FEATURE: <name>" --exclude-dir=.git --exclude-dir=.claude --exclude-dir=tmp --exclude-dir=node_modules --exclude-dir=docs --exclude=CLAUDE.md .`

| Feature | Where |
|---|---|
| <user-login> | <backend/src/auth/> |

## Shared helpers
Look here before writing something new. If something already does the job, don't write it again.

| What it does | Where |
|---|---|
| <request validation schema> | <backend/src/common/validation> |
