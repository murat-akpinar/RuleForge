---
paths:
  - "**/*.{py,ts,tsx,js,jsx,mjs,go,rs,java,kt,rb,php,cs,swift,dart}"
  - "**/*.{vue,svelte}"
  - "**/*.{sh,bash,tf,groovy}"
  - "**/Jenkinsfile*"
---

# Testing

## Red first
- A box that adds or changes behaviour, every fix and every review finding starts with a test that fails. Production code is not touched before that failure is seen.
- Valid red: the test compiled and ran, and it fails for the reason the box is about, which its assertion message shows. A test written but not run is not red. Neither is one that fails on a syntax error, a broken setup or a missing dependency: fix that and run it again.
- The expected value comes from outside the code under test: a literal worked out by hand, the spec, a reference tool. A test that recomputes it the way the code does goes red first too, and then can never disagree with the code.
- A mock returns or raises only what the real dependency does, taken from a recorded response, its docs or its types. Mock at the project's boundary, not between its own modules.
- Boxes with no behaviour (config, docs, the skeleton) need no red.
- Performance work: measure first, then fix the biggest cause. Keep a change only if it is clearly faster and every test still passes; **Verification** shows the times before and after.
- The summary's **Verification** shows both runs: `<test command> → FAILED: <assertion message>`, then `<test command> → ok`.

## What the tests reach
- Edge paths, not only the acceptance example: empty, missing, too long, the object deleted while shown, and every transition `state.md` lists.
- A box that says "like <tool>" (kubectl, git, a reference API) compares its edge cases with that tool's real output: a missing input, ordering, case, an empty result.
- A UI change is checked at the smallest supported size, not only the default one.
- Process exits go through one cleanup path: normal exit, error, panic or uncaught exception, SIGTERM, a closed terminal or pipe. Each has a test, or a manual check named in the summary.
