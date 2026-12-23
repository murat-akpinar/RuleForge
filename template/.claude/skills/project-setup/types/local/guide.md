# Type: local
CLI, TUI, library or desktop program, built and run on the user's machine.

**Check:** the stack's toolchain is installed (`cargo`, `go`, `python3`, `node`…); for a terminal UI also `tmux`.

**Copy:** for a terminal UI, `tui-snapshot.md` → `.claude/skills/tui-snapshot/SKILL.md`, filling in `<build command>` and `<binary>`.

**Add to `CLAUDE.md`:** nothing beyond the three Commands lines.

**Decisions:** components are modules, none without a reason; error format; what is written to disk; how destructive actions are guarded; where build and test run.

**Skeleton:** the package manifest with pinned dependencies and an entry point that does nothing. Verify that it builds.

**First box:** the program builds and runs.
- `--help` exits 0 (a library: one test passes)
- Test and Format + lint exit 0
