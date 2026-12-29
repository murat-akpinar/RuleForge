---
name: close-phase
description: The re-check of a whole phase's work that the phase closure box in docs/todo.md asks for. Use in the closure box, after its other Acceptance gates pass and before the closure commit.
---

# Phase re-check

`r` is the previous `chore: close phase` commit, or the root commit in Phase 1. Write the hash itself into the commands: a shell variable is gone by the next Bash call.

- Run the built-in `code-review` skill (not a plugin's skill of the same name) over `git diff <r>..HEAD`; real findings are fixed or turned into boxes before the closure commit.
- Recurring kinds: group this phase's findings and `fix` commits (`git log <r>..HEAD --grep='^fix' --format='%s%n%b'`) by kind. A kind seen twice gets a mechanism proposal, not another rule line: a lint setting (function length, a banned call), a type that makes the wrong value unrepresentable, a shared test helper or a hook. The user decides; don't add it yourself.
- Lessons that would help other projects: if `CLAUDE.local.md` names a notes folder, offer them as notes there.
- The summary lists what was re-checked and what was not.
