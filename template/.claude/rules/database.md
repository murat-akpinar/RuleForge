---
paths:
  - "**/migrations/**"
  - "**/alembic/**"
  - "**/migrate/**"
  - "**/*.sql"
  - "**/schema.prisma"
  - "**/models/**"
  - "**/entities/**"
---

# Database

## Migrations
- Every schema change is a migration created with the migration tool from the data decision record; the schema is never changed by hand.
- A migration that has been committed is never edited; a new migration fixes it.
- Migrations are backward-compatible with the running code, because during a deploy old and new instances run side by side. Renaming or dropping a column is done in steps: add new → deploy code that uses both → backfill → drop old in a later release.
- A destructive migration (drop, type narrowing, mass delete) gets its own box and my approval.

## Queries
- Foreign keys and columns used in `WHERE`/`ORDER BY` of frequent queries have indexes.
- No query inside a loop over rows (N+1); fetch in one query or batch.
- Writes that must succeed or fail together run in one transaction.
- No outbound call (HTTP, mail, file storage, queue) inside a transaction.
- Uniqueness that matters is a unique constraint; a check before the insert loses the race.
- Every foreign key states its delete behaviour. The default is restrict; cascade only removes rows that cannot exist without their parent.
- Timestamps are stored in UTC.

## Tests
- Tests of queries, constraints and migrations run against the real engine from the data decision record, not an in-memory or different one: a substitute doesn't have the same constraints.
- The test database's name ends in `_test`; the test setup refuses any other name before it drops, truncates or migrates anything.

## Backups
- Before the first production deploy there is a box for backups: schedule, retention, and a restore that has actually been tested.
