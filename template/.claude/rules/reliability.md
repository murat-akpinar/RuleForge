---
paths:
  - "**/*.{py,ts,tsx,js,jsx,mjs,go,rs,java,kt,rb,php,cs,swift,dart}"
---

# Reliability

## Outbound calls
- Every outbound HTTP, database and queue call has an explicit timeout. Library defaults are often "wait forever".
- Retries only for idempotent operations, with a cap and exponential backoff plus jitter. Never retry in a tight loop.
- A failing dependency returns a clear error to the caller; it doesn't hang the request.

## API
- Every list endpoint is paginated with a server-enforced maximum page size. No endpoint returns an unbounded list.
- Operations that move money or create records from a client retry (payments, orders, sign-up) accept an idempotency key; the same key never runs the operation twice.
- One error format across the API, as decided in the architecture decision record.

## Health
- `/api/health` reports only liveness, without touching dependencies or revealing versions. If readiness needs to check the database, it is a separate endpoint.
