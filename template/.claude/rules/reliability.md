---
paths:
  - "**/*.{py,ts,tsx,js,jsx,mjs,go,rs,java,kt,rb,php,cs,swift,dart}"
  - "**/*.{sh,bash,tf,groovy}"
  - "**/Jenkinsfile*"
---

# Reliability

## Outbound calls
- Every outbound HTTP, database and queue call has an explicit timeout. Library defaults are often "wait forever".
- Retries only for idempotent operations, with a cap and exponential backoff plus jitter. Never retry in a tight loop.
- A failing dependency returns a clear error to the caller; it doesn't hang the request.
