#!/usr/bin/env bash
# PreCompact hook: stdout becomes extra instructions for the compaction summary.
# A long box that gets compacted otherwise loses what was tried, and the
# two-fix limit in "When stuck" can't be counted any more.
cat <<'MSG'
Keep these in the summary, verbatim where possible:
- The current box from docs/todo.md: its text and every Acceptance line.
- Which acceptance criteria and tests are green and which are red, with the last error of each red one.
- Every fix attempted for a red one and its result, in order (CLAUDE.md "When stuck" counts them).
- Files changed in this box, and whether the review step and `touch .reviewed` have run.
- Every decision or approval I gave in this session.
MSG
exit 0
