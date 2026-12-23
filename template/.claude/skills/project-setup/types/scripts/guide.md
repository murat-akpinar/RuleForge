# Type: scripts
Shell scripts, Ansible, Jenkins libraries, Terraform: code that changes machines.

**Check:** the linters are installed (`shellcheck`, `ansible-lint`, `terraform`…).

**Copy:** `scripts.md` → `.claude/rules/`. For Ansible, also add `"*.{yml,yaml}"`, `"inventory/**"` and `"**/{tasks,handlers,playbooks,roles,group_vars,host_vars}/**"` to `paths:` in `.claude/rules/security.md`, `testing.md` and `scripts.md`.

**Add to `CLAUDE.md`:**
- Commands: `Test:` is fast, local and never touches another machine (a hook runs it on its own), e.g. `bash -n x.sh && bats tests`, `ansible-playbook --syntax-check`, `terraform validate`. `Format + lint:` is `shellcheck`, `ansible-lint` or `terraform fmt -check`. `Build / run` is the dry run (`--dry-run`, `--check`, `plan`).
- Testing: where no unit test can reach, the failing test is a check on the disposable target that fails before the change.
- Limits: a real run against a machine that isn't disposable needs my approval.

**Decisions:** supported distros and versions; the disposable test target (VM snapshot, container); how a change is undone.

**Skeleton:** the entry script or playbook that parses its options and changes nothing. Verify that the gates pass.

**First box:** the dry run works.
- the gates exit 0
- a dry run on the test target exits 0 and changes nothing

**Closure box:** replace the line coverage line with a smoke cycle on the disposable target: apply works, a second run changes nothing, undo restores the starting state.
