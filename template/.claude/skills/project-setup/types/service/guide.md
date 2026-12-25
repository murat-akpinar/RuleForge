# Type: service
Web app, API or worker that runs in containers behind nginx.

**Check:** `docker compose version`; if it fails, stop and say to install Docker with the compose plugin.

**Copy** (from this folder):
- `docker.md`, `web.md` → `.claude/rules/`; with a frontend also `ui.md`
- `env.example` → `.env.example`
- `dockerignore` → `.dockerignore`
- `verify-flow.md` → `.claude/skills/verify-flow/SKILL.md`, once the dev loop is decided: fill in `<browser check command>`, or delete the "With a frontend" line if there is no frontend

**Add to `CLAUDE.md`:**
- Directory layout: `compose.yaml`, `compose.override.yaml`, `.env.example`, `nginx/` (Dockerfile + nginx.conf). Each container has its own directory and Dockerfile.
- Commands: Dev `docker compose up --build -d` · Production-like `docker compose -f compose.yaml up --build -d` (override is not loaded) · Logs `docker compose logs --tail=100 <service>` · Shell `docker compose exec <service> sh`
- Limits: `docker compose config` prints env values, use `--quiet`; `docker compose down -v` needs my approval.

**Decisions:**
- Components: nginx always exists and is the single entry point; `backend`, `frontend`, `db`, `worker`, `cache` only if needed.
- Architecture: API style and error format. Ask whether it will run on more than one instance; either way decide where sessions, rate-limit counters and uploaded files live (`web.md`).
- Data: database, schema and migration tool, which personal fields are stored and for how long.
- Dev loop: what `compose.override.yaml` bind-mounts and how hot reload works. With a frontend, also what drives the browser for `verify-flow` (e.g. Playwright as a pinned dev dependency).

**Skeleton:** a directory, Dockerfile and `.dockerignore` per component; `nginx/` (`nginxinc/nginx-unprivileged`, 8080 inside); `compose.yaml` and `compose.override.yaml` with only nginx on the host, healthchecks and `depends_on: condition: service_healthy`. Add `.verify/` (screenshots of `verify-flow`) to `.gitignore`. Every required variable goes into `.env.example`; don't create `.env`. Verify with `docker compose config --quiet`.

**First box:** all services come up behind nginx.
- `docker compose up -d` → every service `healthy`
- `curl -s -o /dev/null -w "%{http_code}" "localhost:$(docker compose port nginx 8080 | cut -d: -f2)/api/health"` → `200`
- no service other than nginx has `ports:`

**Add to the closure box:**
- every flow finished so far passes → `verify-flow` skill
- image scan clean → `docker scout cves --only-severity critical,high <image>` or `trivy image --severity CRITICAL,HIGH <image>`
- production frontend build has no source maps → `find <build dir> -name '*.map'` is empty (skip if there is no frontend)

**With a db:** a destructive migration is its own box, and a backups box (schedule, retention, tested restore) comes before the first production deploy (`database.md`).
