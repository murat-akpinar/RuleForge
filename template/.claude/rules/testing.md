---
paths:
  - "**/*.{py,ts,tsx,js,jsx,mjs,go,rs,java,kt,rb,php,cs,swift,dart}"
  - "**/*.{vue,svelte}"
  - "**/*.{sh,bash,tf,groovy}"
  - "**/Jenkinsfile*"
---

# Testing

## Red first
- A box that adds or changes behaviour, every fix and every review finding about behaviour that you fix starts with a test that fails. Production code is not touched before that failure is seen.
- Valid red: the test compiled and ran, and it fails for the reason the box is about, which its assertion message shows. A test written but not run is not red. Neither is one that fails on a syntax error, a broken setup or a missing dependency: fix that and run it again.
- The expected value comes from outside the code under test: a literal worked out by hand, the spec, a reference tool. A test that recomputes it the way the code does goes red first too, and then can never disagree with the code.
- A test drives the behaviour through the public interface, not private functions or internal calls: a refactor that keeps the behaviour breaks no test.
- A mock returns or raises only what the real dependency does, taken from a recorded response, its docs or its types. Mock at the project's boundary, not between its own modules.
- Boxes with no behaviour (config, docs, the skeleton) need no red.
- Performance work: measure first, then fix the biggest cause. Keep a change only if it is clearly faster and every test still passes; **Verification** shows the times before and after.
- The summary's **Verification** shows both runs: `<test command> → FAILED: <assertion message>`, then `<test command> → ok`.

## Not breaking what works
- Before changing the behaviour or signature of a function, type or endpoint that other code uses, find every use of it (`git grep`) and check that a test covers each.
- A use without a test first gets one that pins what it does today. This test is green before the change, the one exception to red first, and its expected value is the current output; if that output looks wrong, ask instead of pinning it. It stays green after the change.

## Finding the cause of a bug
- Before any theory, have one command that shows the reported symptom itself, not a nearby failure, and run it. If none can be built, say what you tried and ask; don't fix blind.
- When the cause isn't evident from that output, write down 2-3 possible causes, each with what would prove it wrong, and test them one at a time. A fix starts from a confirmed cause.
- Once the cause is confirmed, search the whole repo for the same assumption, not only callers of the changed code. The same applies when new code needs a special case that older code lacks. Fix the siblings in this box or add a box for them; the summary names what was searched.
- For an intermittent failure, first raise its rate (loop it, add load, narrow the timing); a single green run proves nothing.
- Temporary debug output carries one tag, `[DEBUG-<box>]`, and `git grep --untracked -nF "[DEBUG-" -- . ':!.claude'` is empty before the commit.

## What the tests reach
- Edge paths, not only the acceptance example: empty, missing, too long, the object deleted while shown, and every transition `state.md` lists.
- A value from an outside system that the code doesn't recognise (a status, condition, enum) is never shown as success: it gets a neutral mark and its raw text. One test feeds an invented value.
- A box that says "like <tool>" (kubectl, git, a reference API) compares its edge cases with that tool's real output: a missing input, ordering, case, an empty result.
- A UI change is checked at the smallest supported size, not only the default one.
- Process exits go through one cleanup path: normal exit, error, panic or uncaught exception, SIGTERM, a closed terminal or pipe. Each has a test, or a manual check named in the summary.
- Test setup or teardown that deletes data or changes a schema (drops, truncates or migrates a database, removes a directory) first checks that its target is a test target, such as a database whose name ends in `_test` or a directory it created itself, and refuses anything else.
