# Tasks

Rules:
- Every box is finished in one session and one commit. If it's big, split it.
- Every box has at least one measurable acceptance criterion.
- A box that builds on or is used by other boxes says so: `Uses:` names and signatures it relies on, `Produces:` the ones it creates. Each box starts in a fresh session, so this is how it learns its neighbours' names.
- Every box has `Run: <model>/<effort>` (main session) and `Agents:` (who checks it: `∥` parallel, `→` in order, optional `model/effort` override). `architect` picks them per box; see its rules.
- **The last box of every phase is the security and test closure.** It cannot be skipped; the next phase doesn't start until it passes.
- Acceptance commands are bash; run them with the Bash tool (Git Bash on Windows).

## Phase 1: Infrastructure

- [ ] All services come up behind nginx
  - Run: sonnet/medium
  - Agents: test-runner
  - Acceptance: after `docker compose up -d` every service is `healthy`
  - Acceptance: `curl -s -o /dev/null -w "%{http_code}" "localhost:$(docker compose port nginx 8080 | cut -d: -f2)/api/health"` → `200`
  - Acceptance: no service other than nginx has `ports:`

- [ ] Phase closure: security and tests
  - Run: sonnet/medium
  - Agents: test-runner → security-reviewer opus/high
  - Acceptance: tests pass → `<test command>`
  - Acceptance: line coverage ≥ 80% (on changed lines if the stack has a diff-coverage tool, otherwise total) → `<coverage command>`
  - Acceptance: format and lint clean → `<lint command>`
  - Acceptance: dependency scan clean → `<npm audit --audit-level=high | pip-audit | govulncheck>`
  - Acceptance: image scan clean → `docker scout cves --only-severity critical,high <image>` or `trivy image --severity CRITICAL,HIGH <image>`
  - Acceptance: no secret leaks → empty output from (Phase 1 scans the whole history, later phases start at the previous `chore: close phase` commit):
    `r=$(git log --grep='^chore: close phase' -1 --format=%H); [ -n "$r" ] && r="$r..HEAD"; git log -p $r -- . ':!.env.example' | grep -nEi "^\+.*(password|secret|token|api[_-]?key)[a-z_]*[[:space:]]*[:=][[:space:]]*[\"']?[^\$\"'[:space:]<{][^[:space:]]{5,}" | grep -vE 'environ|getenv|process\.env'`
  - Acceptance: production frontend build has no source maps → `find <build dir> -name '*.map'` is empty (skip if there is no frontend)
  - Acceptance: `security-reviewer` returns PASS on the files changed in this phase (all of `security.md`, including personal data and deletion); findings are fixed or written to a decision record. Files:
    `r=$(git log --grep='^chore: close phase' -1 --format=%H); [ -n "$r" ] && r="$r..HEAD"; git log --name-only --format= $r | sort -u`
  - Acceptance: the phase re-check of `CLAUDE.md` → End of phase is done: review findings fixed or boxed, recurring kinds proposed as mechanisms
  - Acceptance: `.env.example` up to date, `docs/MAP.md` up to date
  - Acceptance: every `TODO` in code is done or turned into a box → `grep -rn "TODO" --exclude-dir=.git --exclude-dir=.claude --exclude-dir=tmp --exclude-dir=node_modules --exclude-dir=docs --exclude="*.md" .`

## Phase 2: <name>

- [ ] <task>
  - Run: <sonnet/medium>
  - Agents: <test-runner → security-reviewer opus/high>
  - Uses: <e.g. `get_current_user() -> User` from Phase 1>
  - Produces: <e.g. `POST /api/orders`, `create_order(user, items) -> Order`>
  - Acceptance: <measurable criterion>

- [ ] Phase closure: security and tests
  - <Same as the Phase 1 closure box>
