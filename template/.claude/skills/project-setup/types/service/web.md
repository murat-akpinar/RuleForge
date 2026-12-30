---
paths:
  - "**/*.{py,ts,tsx,js,jsx,mjs,go,rs,java,kt,rb,php,cs,swift,dart}"
  - "**/*.{vue,svelte,astro,html}"
  - "**/*.sql"
---

# Web services

Applies on top of `security.md` and `reliability.md`.

## Logging and output
- Every log line carries the request id set by nginx, so one request can be followed across instances.
- Production frontend builds don't `console.log` data.
- HTML output is produced with the template engine's auto-escaping. `innerHTML` and `dangerouslySetInnerHTML` are not used.
- File uploads: type is validated by magic bytes, a random name is assigned, stored outside the webroot, size is limited.
- If an outbound request URL is derived from user input, an allowlist of domains is enforced (SSRF).

## The browser is hostile (anyone can open F12)
- Everything shipped to the browser is public: no secrets in frontend env (`VITE_*`, `NEXT_PUBLIC_*`, `REACT_APP_*`) or bundles. Production serves no source maps.
- Session and refresh tokens live in `HttpOnly; Secure; SameSite` cookies, not `localStorage` or `sessionStorage`. With cookie auth, CSRF protection is on.
- The server never trusts a client-sent price, total, role, owner id or user id; it takes the user from the session and recomputes.
- Responses return only the fields the caller may see (DTO/serializer allowlist), not the whole model. A field hidden in the UI is still visible in the Network tab.
- CORS uses an explicit origin allowlist; never `*` together with credentials.
- Login, password reset, sign-up and expensive endpoints are rate-limited.

## Authentication and authorization
- Authorization is checked in the service layer. Hiding something in the UI is not a check.
- Every record access checks ownership: does this record really belong to this user.
- Passwords are stored with argon2id or bcrypt (cost ≥ 12). Don't write your own hash or encryption algorithm.
- Access tokens live ≤ 15 minutes. Refresh tokens rotate on every use; reuse of an already-used one revokes the whole token family.
- Logout and password change revoke the user's refresh tokens.
- JWT: signature verified with a fixed algorithm (`none` and algorithm switching rejected), plus `exp`, `iss`, `aud`. Signing keys carry a `kid` so they can rotate.
- API keys: stored hashed, shown once at creation, scoped to what they may do, with an expiry. Two keys can be active at once, so rotation needs no downtime.
- Login errors don't reveal whether the account exists.

## Personal data
- Collect only what a v1 flow needs. Each personal field has a reason and a retention period in a decision record.
- A user's data can be exported and deleted on request (GDPR or the local equivalent, e.g. KVKK). Deletion also reaches third-party copies; backups holding it expire within the stated retention period.

## Running on more than one instance
- App processes are stateless: sessions, rate-limit and lockout counters, and revocation lists live in a shared store (db/redis), not in process memory. No sticky sessions.
- Uploaded files go to shared storage, not the container's disk.
- Scheduled jobs run once across all instances (a lock or a single worker), not once per instance.
- The client IP is read from `X-Forwarded-For` only as set by nginx, never from a client-supplied header.
- On `SIGTERM` a process stops taking new requests and finishes in-flight ones before exiting.

## API
- Every list endpoint is paginated with a server-enforced maximum page size. No endpoint returns an unbounded list.
- Operations that move money or create records from a client retry (payments, orders, sign-up) accept an idempotency key; the same key never runs the operation twice.
- One error format across the API, as decided in the architecture decision record.
- After the first release, a route, field, enum value or error code that a client uses is changed in steps: add the new one, move the clients, remove the old one in a later release. A new meaning under an unchanged name is breaking too, and no compiler or test sees it.

## Health
- `/api/health` reports only liveness, without touching dependencies or revealing versions. If readiness needs to check the database, it is a separate endpoint.
