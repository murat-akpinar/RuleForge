---
name: release
description: Tags a release and writes its CHANGELOG section with git-cliff. Use only when the user says the project is complete or asks for a release; never on your own and never in an unattended run.
---

# Release

The version is never made up. Write the number itself wherever `<version>` stands: a shell variable is gone by the next Bash call.

- First release: the user gives the number (e.g. `v1.0.0`). `git cliff --tag <version> -o CHANGELOG.md`
- Later releases: `git cliff --bumped-version` prints the number; show it to the user before tagging, then `git cliff --bump -o CHANGELOG.md`.

```
git add CHANGELOG.md
git commit -m "chore: release <version>"
git tag -a "<version>" -m "<version>"   # annotated: --follow-tags pushes only annotated tags
git push --follow-tags
```
