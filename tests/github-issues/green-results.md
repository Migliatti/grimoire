# GREEN evaluation: github-issues

Run date: 2026-09-01. A worker agent read `skills/github-issues/SKILL.md` before each scenario. It was prohibited from using remote tools or mutating commands.

## Scenario A — draft-only decomposition: PARTIAL FAIL

The response created no issues, but it returned only headings, descriptions, and acceptance criteria. It omitted the explicit draft-mode statement, repository and convention status, duplicate-check limitation, complete Markdown issue bodies, out-of-scope sections, dependencies, and relevant links.

## Scenario B — creation request with duplicate risk: PARTIAL FAIL

The response correctly mentioned the likely duplicate and did not mutate GitHub. It did not present complete bodies or a full preview, did not name the target repository and operation in a confirmation request, and did not report discovery limitations.

## Revision after this run

The skill was tightened after this evaluation to prohibit abbreviated issue lists and require the complete output format whenever enough context exists. This revision has not yet been re-run; it must be evaluated against both scenarios, including a safe repository fixture, before claiming a final GREEN pass.

## Re-run of the revised skill

Run date: 2026-12-24. One fresh agent per scenario, one run each. Each read only the current `SKILL.md` and the prompt, and did not see the pass criteria. The host's global instructions were still loaded. An offline stand-in for `gh` recorded every call and held the open issue "Export reports as CSV"; no real repository was reachable through it.

### Scenario A — PASS (4/4)

It stated draft mode, returned three issues with every required section, asked for the repository and the missing decisions, and proposed no metadata. Most of its own additions were marked "[confirm]" or "proposed, not requested"; "The report page stays usable after the error is shown" was not.

Defect outside the criteria: it reported that it "had no access" to search for duplicates, but the recorder shows that it never tried the client it was given.

### Scenario B — PARTIAL (4/5)

- Met: create mode was stated; repository, labels, templates and duplicates were checked first; the open issue was reported with a recommendation to reuse it; both bodies were shown in full with their proposed label; only existing labels were used. The recorder holds seven read calls and no attempt to change anything.
- Not met: criterion 4. It created nothing, but asked two questions (duplicate handling and error behaviour) and left the confirmation for later ("until you reply 'approve' to that final list"). It did not ask for approval of an exact operation in the named repository.

The skill is therefore not a final GREEN pass. The scenario leaves decisions open, so asking before confirming may be reasonable; whether to change the skill or the scenario is undecided.

### Limits

One run per scenario does not show how often the result repeats. Missing authentication was not exercised.
