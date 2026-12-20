---
paths:
  - "**/*.{py,ts,tsx,js,jsx,mjs,go,rs,java,kt,rb,php,cs,swift,dart}"
  - "**/*.{vue,svelte}"
---

# State

Bugs here pass the tests of the box that adds the state and show up later, when another box adds a transition.

- When a field is added to long-lived state (a flag, a filter, a selection, a timer, a pending request, a cache entry), the same change lists the transitions that must reset or keep it: switching account, tenant, context or page; changing what is selected; logout; reconnect; an error; the object being deleted and coming back. Each listed transition has a test that drives it and checks the field.
- Background work (timers, retries, in-flight requests, subscriptions) carries the id of the session or context it was started for. A result for a stale id is dropped, not applied, and leaving a context cancels its work.
- A quit or cancel already asked for is never undone by a later event.
- A selection is kept by the object's identity (id, uid, key), not by its row index, while rows arrive, sort or filter.
- Blocking I/O never runs on the UI or event-loop thread, including reads that look instant (a local config file).
