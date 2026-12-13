---
paths:
  - "**/Dockerfile*"
  - "**/compose*.y*ml"
  - "**/docker-compose*.y*ml"
  - "**/*.conf"
  - "nginx/**"
---

# Docker and Networking

## Network
- Only nginx publishes a port to the host: `ports: ["${HTTP_PORT:-80}:8080"]`. No other service has `ports:`, the database included.
- Services reach each other over the internal network by service name. Manual database access: `docker compose exec db psql -U <user> <db>`.
- All external traffic goes through nginx: `/` → frontend, `/api` → backend.

## Images
- Versions are pinned (`postgres:16.4-alpine`). `latest` is not used.
- Use `nginxinc/nginx-unprivileged` for nginx; the official `nginx` image runs the master process as root. This image listens on 8080 inside the container.
- Multi-stage builds: build tools do not stay in the runtime image.
- Containers don't run as root (`USER app`). Don't give `user:` to the official postgres/redis images; they drop privileges themselves.
- `.dockerignore` is read from the root of the build context. With `build: ./backend`, the root `.dockerignore` **does not apply**; every component carries its own `.dockerignore` (at least `.env`, `tmp/`, tests, dependency directories). The root file applies only with `context: .`.

## Health and startup order
- Every service has a `healthcheck`, and `depends_on` → `condition: service_healthy`. Otherwise nginx comes up before the backend is ready and returns 502.
- alpine/slim images have no `curl`: use `wget -qO- http://localhost:8000/api/health || exit 1` or a language-specific check.
- The backend serves `/api/health` as a liveness check: no dependency calls, no version or configuration (see `reliability.md`). Startup order comes from each dependency's own healthcheck, e.g. `pg_isready` for postgres.

## Settings and data
- Settings are read only from env variables. When a new variable is added, `.env.example` is updated too.
- Persistent data lives in named volumes. Logs go to stdout; no log files inside containers.
- File names: `compose.yaml` (base/prod) and `compose.override.yaml` (dev: bind mount, hot reload). The override merges automatically; with `-f compose.yaml` it is not loaded, and that is the production-like run.

## nginx
- `server_tokens off;`
- `client_max_body_size` is set explicitly.
- Security headers: `X-Content-Type-Options: nosniff`, `X-Frame-Options: DENY`, `Referrer-Policy: strict-origin-when-cross-origin`, a CSP suited to the project.
- nginx is the edge, so it overwrites rather than appends: `proxy_set_header X-Forwarded-For $remote_addr;` plus `X-Forwarded-Proto`. A client-sent value never reaches the app. The real client IP is logged.
- `proxy_set_header X-Request-ID $request_id;` and `$request_id` in the access log format, so one request can be followed through every service.
- Upstream headers that reveal the stack are dropped: `proxy_hide_header X-Powered-By;`.
- In production, source maps are not served: `location ~* \.map$ { return 404; }`.
- If TLS is needed, a separate decision record and todo box are opened. Local development uses plain http.

## Verification
- `docker compose config --quiet` — syntax check. The printing form resolves and shows env values; don't use it.
- `docker compose up -d && docker compose ps` — every service must be `healthy`.
