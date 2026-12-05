---
paths:
  - "**/*.{py,ts,tsx,js,jsx,mjs,go,rs,java,kt,rb,php,cs}"
  - "**/*.{vue,svelte,astro,html}"
  - "**/*.sql"
---

# Security and Code Quality

Source: OWASP Top 10 and the SonarQube "Sonar way" rule set. Followed while writing code, checked item by item at phase closure.

## Secrets
- Secrets, passwords, tokens, API keys and connection strings never go into code, tests, logs or sample data. Env variables only.
- When a new env variable is added, it is added to `.env.example` too (name and short description only, no value).
- Data going to logs is masked: passwords, tokens, ID numbers, cards, emails.

## Input and output
- External input is validated server-side against a schema: type, length, range, format, allowed values. Client-side validation is not a security control.
- SQL is written only with parameterized queries. String concatenation is forbidden; with an ORM, raw SQL is parameterized too.
- When running shell commands, don't use a shell; pass an argument array. User data is never embedded in a command line.
- HTML output is produced with the template engine's auto-escaping. `innerHTML` and `dangerouslySetInnerHTML` are not used.
- File uploads: type is validated by magic bytes, a random name is assigned, stored outside the webroot, size is limited.
- If an outbound request URL is derived from user input, an allowlist of domains is enforced (SSRF).

## Authentication and authorization
- Authorization is checked in the service layer. Hiding something in the UI is not a check.
- Every record access checks ownership: does this record really belong to this user.
- Passwords are stored with argon2id or bcrypt (cost ≥ 12). Don't write your own hash or encryption algorithm.
- Tokens are short-lived and must be revocable after logout.
- Security-relevant randomness comes from a cryptographic generator (`secrets`, `crypto.randomBytes`), not `random`/`Math.random`.
- Error responses leak no internals: no stack traces, SQL errors, file paths or version info.

## SonarQube rules
- Cognitive complexity ≤ 15 per function. If exceeded, split the function.
- Function ≤ 50 lines, ≤ 5 parameters, ≤ 3 levels of nested blocks.
- Duplication ≤ 3%. If the same block is about to be written a third time, extract a shared function and list it under `docs/MAP.md` → Shared helpers.
- No empty `catch`. An error is either handled or re-raised with context; never swallowed to return `null`.
- No dead code or commented-out code is committed; history is already in git.
- No magic numbers or strings; use named constants.
- No `any`, implicit types or type coercion. Public functions have explicit return types.
- Resources (files, connections, sockets) are closed with `with` / `defer` / `try-finally`.
- No `TODO` left in code; the work goes into `docs/todo.md` as a box.
- Every function containing branching, computation or an authorization check comes with at least one test.

## Phase closure gate
- Line coverage on new code ≥ 80%, duplication ≤ 3%, zero new blocker/critical findings.
- No critical or high CVEs in dependency and image scans.
- If a Sonar server is set up, `sonar-project.properties` is added in a single box; until then this list is checked by hand.
