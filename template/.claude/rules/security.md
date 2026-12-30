---
paths:
  - "**/*.{py,ts,tsx,js,jsx,mjs,go,rs,java,kt,rb,php,cs,swift,dart}"
  - "**/*.{vue,svelte,astro,html}"
  - "**/*.sql"
  - "**/*.{sh,bash,tf,groovy}"
  - "**/Jenkinsfile*"
---

# Security and Code Quality

Source: OWASP Top 10 and the SonarQube "Sonar way" rule set. Followed while writing code; `security-reviewer` checks it per sensitive box and over the whole phase at closure.

## Secrets
- Secrets, passwords, tokens, API keys and connection strings never go into code, tests, logs or sample data. They come from env variables or the stack's secret store (Ansible Vault, kubeconfig, a keyring).
- When a new env variable is added, it is added to `.env.example` too, with a short description. No secret values there; a non-secret default (a port) is fine.
- A secret has no default value in code (`getenv("JWT_SECRET", "dev")` is forbidden). A missing required variable stops startup with a clear error.

## Logging
- Log an allowlist of fields, never whole request bodies, headers or objects. `Authorization`, `Cookie` and `Set-Cookie` are never logged.
- Values that must appear are masked: passwords, tokens, ID numbers, cards, emails, phone numbers.
- Tokens never travel in URLs; query strings end up in access logs and browser history.
- Error trackers (Sentry etc.) scrub the same fields before sending.

## Input and output
- External input is validated server-side against a schema: type, length, range, format, allowed values. Client-side validation is not a security control.
- SQL is written only with parameterized queries. String concatenation is forbidden; with an ORM, raw SQL is parameterized too.
- A program runs commands with an argument array, not through a shell. A shell script quotes every expansion and never `eval`s outside data.
- A destructive or remote write acts only on an explicitly named target, after a confirmation that states the consequence.
- Outside text is sanitised before it becomes part of a file path (`../` must not escape).
- Text from outside the program (API responses, files, other services) that is shown on screen, in a terminal or in logs is cleaned of control characters and length-capped once, where it enters: one function or type that every caller goes through, not a strip at each place it's used.
- Security-relevant randomness comes from a cryptographic generator (`secrets`, `crypto.randomBytes`), not `random`/`Math.random`.
- Error messages shown to outsiders leak no internals: no stack traces, SQL errors, file paths or version info.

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
- Every function containing branching, computation or an authorization check is covered by at least one test, through the public interface (`testing.md`).
- If a Sonar server is set up, `sonar-project.properties` is added in a single box; until then these limits are checked by hand.
