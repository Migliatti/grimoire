---
name: debug-root-cause
description: Use when something is broken, failing, slow or behaving unexpectedly. It is the skill that covers bug fixes at every triage level, including small level 0 fixes. Read it before changing any code or configuration.
---

# Debug Root Cause

Find the cause before the fix. Respond in the user's language unless the user requests otherwise, and explain the cause in everyday words.

## Workflow

1. **Reproduce.** Read the whole error, then trigger the failure and see it yourself before editing anything. If you cannot trigger it, gather evidence and say so; do not guess.
2. **Locate.** Follow the bad value or state back to where it starts. Check recent changes and compare with a similar case that works. When several parts are involved, check what goes in and out of each to see which one breaks.
3. **Explain.** State one cause and the evidence for it. If the evidence does not settle it, test one hypothesis at a time with the smallest probe, and undo probes that fail.
4. **Fix once, at the source.** Check who else uses the code you will change. Turn the reproduction into an automated test when the project has tests, and see it fail before the fix. Leave unrelated improvements out.
5. **Confirm.** Repeat the original reproduction, then run the project's tests. Report any failure, including ones you did not cause.

## Limits

- After three failed fixes, stop. Tell the user what was tried and what it showed, and question the design before a fourth.
- In an emergency, a temporary workaround is allowed when it is labelled as one and the cause is still open in the report.
- Reproduce on local or test data. Do not trigger a failure that would delete data, spend money or reach other people without explicit approval.
- Never print secrets while collecting evidence.
