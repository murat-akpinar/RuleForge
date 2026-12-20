---
paths:
  - "**/*.{py,ts,tsx,js,jsx,mjs,go,rs,java,kt,rb,php,cs,swift,dart}"
  - "**/*.{vue,svelte,astro,html}"
  - "**/*.sql"
---

# Security and Code Quality

Source: OWASP Top 10 and the SonarQube "Sonar way" rule set. Followed while writing code; `security-reviewer` checks it per sensitive box and over the whole phase at closure.

## Secrets
- Secrets, passwords, tokens, API keys and connection strings never go into code, tests, logs or sample data. Env variables only.
- When a new env variable is added, it is added to `.env.example` too, with a short description. No secret values there; a non-secret default (a port) is fine.
- A secret has no default value in code (`getenv("JWT_SECRET", "dev")` is forbidden). A missing required variable stops startup with a clear error.

## Logging
- Log an allowlist of fields, never whole request bodies, headers or objects. `Authorization`, `Cookie` and `Set-Cookie` are never logged.
- Values that must appear are masked: passwords, tokens, ID numbers, cards, emails, phone numbers.
- Tokens never travel in URLs; query strings end up in access logs and browser history.
- Error trackers (Sentry etc.) scrub the same fields before sending.
- Every log line carries the request id set by nginx, so one request can be followed across instances.
- Production frontend builds don't `console.log` data.

## Input and output
- External input is validated server-side against a schema: type, length, range, format, allowed values. Client-side validation is not a security control.
- SQL is written only with parameterized queries. String concatenation is forbidden; with an ORM, raw SQL is parameterized too.
- When running shell commands, don't use a shell; pass an argument array. User data is never embedded in a command line.
- Text from outside the program (API responses, files, other services) that is shown on screen, in a terminal or in logs is cleaned of control characters and length-capped once, where it enters: one function or type that every caller goes through, not a strip at each place it's used.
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
- Security-relevant randomness comes from a cryptographic generator (`secrets`, `crypto.randomBytes`), not `random`/`Math.random`.
- Error responses leak no internals: no stack traces, SQL errors, file paths or version info. Login errors don't reveal whether the account exists.

## Personal data
- Collect only what a v1 flow needs. Each personal field has a reason and a retention period in a decision record.
- A user's data can be exported and deleted on request (GDPR or the local equivalent, e.g. KVKK). Deletion also reaches third-party copies; backups holding it expire within the stated retention period.

## Running on more than one instance
- App processes are stateless: sessions, rate-limit and lockout counters, and revocation lists live in a shared store (db/redis), not in process memory. No sticky sessions.
- Uploaded files go to shared storage, not the container's disk.
- Scheduled jobs run once across all instances (a lock or a single worker), not once per instance.
- The client IP is read from `X-Forwarded-For` only as set by nginx, never from a client-supplied header.
- On `SIGTERM` a process stops taking new requests and finishes in-flight ones before exiting.

## SonarQube rules
- Cognitive complexity ≤ 15 per function. If exceeded, split the function.
- Function ≤ 50 lines, ≤ 5 parameters, ≤ 3 levels of nested blocks.
- Duplication ≤ 3%. If the same block is about to be written a third time, extract a shared function and list it under `docs/MAP.md` → Shared helpers.
- No empty `catch`. An error is either handled or re-raised with context; never swallowed to return `null`.
- No fallback that hides a failure (`.catch(() => [])`, a default value on error, `unwrap_or_default` on an I/O result): the caller or the user can still tell it failed, and the log has the cause.
- No dead code or commented-out code is committed; history is already in git.
- No magic numbers or strings; use named constants.
- No `any`, implicit types or type coercion. Public functions have explicit return types.
- Resources (files, connections, sockets) are closed with `with` / `defer` / `try-finally`.
- Every function containing branching, computation or an authorization check comes with at least one test.
- If a Sonar server is set up, `sonar-project.properties` is added in a single box; until then these limits are checked by hand.
