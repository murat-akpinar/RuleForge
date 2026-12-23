---
paths:
  - "**/*.{sh,bash,tf,groovy}"
  - "**/Jenkinsfile*"
  - "**/{tasks,handlers,playbooks,roles}/**/*.{yml,yaml}"
---

# Code that changes machines

- Read-only and dry-run modes write nothing to the target.
- A change that can be undone keeps what it replaces; the undo is tested, not assumed.
- Running it a second time changes nothing (Ansible: `changed=0`).
- Every prompt goes through one confirm function that honours `--yes`; nothing else reads stdin.
- Nothing cuts off the access you came in on (SSH, firewall, VIP) without a timed rollback.
- Behaviour is verified on the disposable test target, never on the development machine; **Verification** says what was seen there.
