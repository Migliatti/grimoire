---
name: test-first
description: Use when adding or changing code logic that can break, such as calculations, rules, branches, parsing, money, permissions or data changes. It is the skill that covers that work at every triage level, including small level 0 functions. Read it before writing the implementation.
---

# Test First

See the test fail, then write the code. A test that never failed has not shown that it can catch the problem. Respond in the user's language unless the user requests otherwise.

## When not to use

Skip it for text, styling, configuration, generated code, renames and throwaway sketches. Do the change and check it directly.

## Cycle

1. **Write the test.** Find and open the existing test file first, and add to it. Never overwrite a file you have not read; an empty or failed listing does not prove that it does not exist. Use the project's own test tool and style. Cover the requested behavior and the edge cases that matter, through real code; replace only what is slow, paid or external.
2. **See it fail.** Run it before touching the implementation. It must fail because the behavior is missing, not because of a typo in the test. If it passes, the behavior already exists or the test is wrong. A missing function or module is a valid first failure.
3. **Write the minimum code** that passes. Add nothing the request does not need.
4. **See it pass**, then run the project's whole test suite. Fix the code, not the test, unless the test contradicts the request.
5. **Clean up** only what you just wrote, keeping the tests green.

Small related cases may share one cycle. Separate behaviors get separate cycles.

## Limits

- If the code came first, do not delete it. Write the test, then break or set aside your own new code briefly to see the test fail, and restore it. Never discard code the user wrote.
- If the project has no tests, use the language's built-in option. Do not install a test tool without approval.
- When a behavior cannot reasonably be tested automatically, say so and state how it was checked.
