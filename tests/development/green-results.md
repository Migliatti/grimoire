# GREEN results

2026-12-24, same setup as RED, with the new skills.

- First version, one run each: CI-01, CI-02, TF-02 and DB-01 met, though DB-01 did not load its skill. TF-01 failed: the skill was not loaded, and the existing test file was overwritten.
- After the descriptions named level 0 work, three runs each: skills loaded in 6 of 6 and the failure was seen before the implementation in 6 of 6. In 2 of 3 TF-01 runs the existing test was lost, because a shell alias returned an empty listing and an unmatched `tests/*.py` pattern aborted the read in zsh.
- After adding the rule to open the existing test file and never overwrite an unread file, TF-01 ran three more times: skill loaded and existing test kept in 3 of 3. In one of them the test and the code were written in one chained command, so the failure ran first but was not read before coding.

Not covered: longer conversations with `clarify-idea`, the three-failed-fixes limit, and hosts other than Claude Code. CI-01, CI-02, TF-02 and DB-01 were not repeated after the last edit, which changed only `test-first`.
