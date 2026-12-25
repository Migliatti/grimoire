---
name: orchestration
description: Front door that routes requests to one skill or runs a reviewed swarm of temporary peers.
entrypoint: orchestrate
skills:
  - orchestrate
  - model-routing-policy
  - evolve-skills
---

# Orchestration chain

## Purpose

`orchestrate` is the entry point to the catalog. It states a level for each request, routes it to the narrowest skill, and for larger work opens a swarm: peers claim tasks from a shared queue and review each other, and a final critic judges the result. The main agent keeps decisions, final verification, version control, and the conversation with the user.

The manifest frontmatter above is the source of truth for composition. The canonical instructions remain in the referenced skill directories.

## Entrypoint

Start with [`orchestrate`](../skills/orchestrate/SKILL.md). In Claude Code the plugin also applies it passively through a session hook.

## Included skills

- [`orchestrate`](../skills/orchestrate/SKILL.md) triages and routes requests and runs the swarm.
- [`model-routing-policy`](../skills/model-routing-policy/SKILL.md) defines the `economy` and `advanced` profiles used by peers and the critic.
- [`evolve-skills`](../skills/evolve-skills/SKILL.md) receives repeated routing failures.

Any other skill in the catalog, including chain entrypoints such as `business-direction`, can be routed to and keeps its own gates.

## Main flow

```text
request
→ triage: level 0 to 3 (brainstorm first when ambiguous)
→ level 0: route to one skill or answer directly
→ level 1: main agent → critic
→ levels 2 and 3: queue → peers work and review each other → critic
→ final report
```

At most two retries follow a rejection; after that the main agent stops and reports the block.

## Persistence

The run folder is the state: `.grimoire/tasks/<slug>/` in a Git project, outside versioned content, or the user data directory described in [`swarm.md`](../skills/orchestrate/swarm.md) otherwise. It holds the goal, queue, board, status, and critic dossier.

## Standalone use

Every other skill works without this chain. Without helpers or a POSIX shell, `orchestrate` runs the roles as sequential passes and reports that they were not independent.

## Installation

Install the three skill directories listed in the manifest, plus any skill you want it to route to, then invoke `orchestrate` through the host's documented interface:

- [Install for Claude Code](../docs/installation/claude-code.md)
- [Install for Codex](../docs/installation/codex.md)
- [Install for Pi](../docs/installation/pi.md)
- [Install for Hermes Agent](../docs/installation/hermes-agent.md)
