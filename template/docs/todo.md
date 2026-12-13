# Tasks

Rules:
- Every box is finished in one session and one commit. If it's big, split it.
- Every box has at least one measurable acceptance criterion.
- **The last box of every phase is the security and test closure.** It cannot be skipped; the next phase doesn't start until it passes.

## Phase 1: Infrastructure

- [ ] All services come up behind nginx
  - Acceptance: after `docker compose up -d` every service is `healthy`
  - Acceptance: `curl -s -o /dev/null -w "%{http_code}" localhost/api/health` → `200`
  - Acceptance: no service other than nginx has `ports:`

- [ ] Phase closure: security and tests
  - Acceptance: tests pass → `<test command>`
  - Acceptance: line coverage on new code ≥ 80% → `<coverage command>`
  - Acceptance: format and lint clean → `<lint command>`
  - Acceptance: dependency scan clean → `<npm audit --audit-level=high | pip-audit | govulncheck>`
  - Acceptance: image scan clean → `docker scout cves --only-severity critical,high <image>` or `trivy image --severity CRITICAL,HIGH <image>`
  - Acceptance: no secret leaks → `git log -p <phase start>..HEAD | grep -nEi '(password|secret|token|api[_-]?key)[[:space:]]*[:=]'` is empty
  - Acceptance: production frontend build has no source maps → `find <build dir> -name '*.map'` is empty (skip if there is no frontend)
  - Acceptance: the `.claude/rules/security.md` checklist was reviewed; findings were either fixed or written to a decision record
  - Acceptance: `.env.example` up to date, `docs/MAP.md` up to date

## Phase 2: <name>

- [ ] <task>
  - Acceptance: <measurable criterion>

- [ ] Phase closure: security and tests
  - <Same as the Phase 1 closure box>
