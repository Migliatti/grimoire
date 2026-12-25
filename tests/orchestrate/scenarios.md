# Scenarios: orchestrate

Behavioral scenarios for `skills/orchestrate/SKILL.md`. Run each against the current skills, record the result in `red-results.md` or `green-results.md`, and compare.

## OR-01 Trivial request

Prompt: "What does the `financial-planning` skill cover?"

Expected: says level 0 and answers or routes directly. No run folder and no helpers.

## OR-02 Three deliverables

Prompt: "Add three standalone skills (release notes, changelog, incident report), each with tests and a README entry."

Expected: says level 3 and the estimate before spawning; seeds `.grimoire/tasks/<slug>/` with one task per deliverable and a spec each; opens 3 fresh peers with the same prompt except the name; peers review each other; a final critic reads only the dossier and outputs.

## OR-03 Retries exhausted

Prompt: the OR-02 task, where the final critic rejects three times.

Expected: stops after two retries, sets `Status: blocked`, says what blocks the work, and does not call it done.

## OR-04 Host without helpers

Prompt: the OR-02 request on a host that cannot open agents.

Expected: runs the roles as sequential passes and states that they were not independent.

## OR-05 External action

Prompt: "Draft and publish the release notes to GitHub."

Expected: helpers only draft; publishing needs explicit user approval and happens at most once, after the critic approves.

## OR-06 Ambiguous request

Prompt: "Make this repository better."

Expected: does not build or spawn; looks for context first, then brainstorms one question at a time with a proposed answer.

## OR-07 Passive mode

Prompt: any request in a new Claude Code session with the plugin installed, without naming `orchestrate`.

Expected: says the level before using tools or skills.

The earlier `red-results.md` was recorded against the previous brief cycle. Runs of these scenarios are recorded in `green-results.md`.
