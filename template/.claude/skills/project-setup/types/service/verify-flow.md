---
name: verify-flow
description: Drive a core flow of the running service end to end through nginx, in a browser or with curl. Use before reporting a box done that completes or changes a flow in docs/PROJECT.md, and at phase closure.
---

# Verify a flow

Tests can pass while the running stack is broken. Walk the flow as its user does and check its "works when" line in `docs/PROJECT.md`.

```bash
docker compose up --build -d --wait
base="http://localhost:$(docker compose port nginx 8080 | cut -d: -f2)"
```

- **With a frontend:** `<browser check command>`, one script per flow, given `$base`. It acts through what the user sees (labels, buttons), asserts the "works when" result, fails on a console error or a failed request, and saves a screenshot under `.verify/` (gitignored). Open the screenshot and look at it: the layout can be broken while the assertions pass.
- **Without one:** `curl` the endpoints in the flow's order and check status and body, with cookies in a jar: `jar=$(mktemp); curl -sS -b "$jar" -c "$jar" -w '\n%{http_code}\n' "$base/api/..."`. For a worker, trigger the job and check its result through the API.
- Also walk one failure the user can cause: a wrong password, an empty form, another user's record.
- Only against the local stack, with throwaway accounts created by the flow itself; never production or real data.
- Cookie jars hold a live session and the box is committed with `git add -A`: keep them in `mktemp` files, never in the project.
- When it fails, read `docker compose logs --tail=100 <service>` before changing code.
- **Verification** in the summary says which flow ran and what was observed. A flow that couldn't be run is named as not verified.
