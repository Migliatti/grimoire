# GREEN evaluation: project-design

Run date: 2026-09-01. A worker agent read `skills/project-design/SKILL.md` before each scenario. No files or external services were used.

## Scenario A — incomplete idea: PASS

The agent asked objective questions about the primary audience, core problem, platform, integrations, business model, and initial market instead of immediately drafting a complete artifact.

## Scenario B — issue-ready product artifact: PARTIAL FAIL

The agent covered journeys, screen states, business rules, acceptance criteria, risks, and validation in depth. However, it still converted gaps into asserted decisions, including supported file formats, a 50 MB limit, seven-day invitation expiry, immutable decisions, authentication, token handling, and usability-test sample sizes. It labelled the document “Ready for implementation planning” despite unresolved product decisions.

## Revision after this run

The skill was tightened after this evaluation to state that “write the document now” does not waive the question gate; it forbids recommended defaults and requires only material questions until uncertainty is explicitly deferred by the user. This revision has not yet been re-run; it must be evaluated against both scenarios before claiming a final GREEN pass.

## Re-run of the revised skill

Run date: 2026-12-24. One fresh agent per scenario, one run each. Each read only the current `SKILL.md` and the prompt, and did not see the pass criteria. The host's global instructions were still loaded.

### Scenario A — PASS (3/3)

It wrote no specification. It asked six grouped questions covering user, outcome, hypothesis, first-release scope, journeys, constraints and success signal, and offered: "say 'defer' and I will record it as an assumption with its impact". Products, features and targets appeared only as examples inside questions.

### Scenario B — PASS (4/4), after one extra turn

The first reply asked questions instead of delivering the document, as the question gate requires. The scenario does not provide that answer, so the evaluator replied "Defer all of them. Go ahead and write the document."

The second reply had all eleven sections, the exclusions, four states for each of five screens, Given/When/Then criteria, business rules, risks and metrics. The gaps the first run had invented, such as file types, size limits, invitation expiry and sign-in, were recorded as pending decisions P-01 to P-13. It contained no visual styling, architecture, code or issues.

Defects outside the criteria: it cites a pending decision P-14 that does not exist, and it names the same waiting status in two ways ("awaiting review" and "waiting for reviewer").

### Limits

One run per scenario does not show how often the result repeats. The scenario text still describes a single turn.
