# Install skills for Claude Code

This guide separates Claude Code's verified discovery behavior from this repository's generic clone-and-copy workflow. It does not claim that every skill in this catalog has been behaviorally tested on every Claude Code release or interface.

## Verified Claude Code discovery

Anthropic's current official [Extend Claude with skills](https://code.claude.com/docs/en/slash-commands) documentation says Claude Code loads a skill from a directory containing `SKILL.md`. It documents these local scopes:

| Scope | Verified discovery path |
|---|---|
| Personal | `~/.claude/skills/<skill-name>/SKILL.md` |
| Project | `.claude/skills/<skill-name>/SKILL.md` |
| Plugin | `<plugin>/skills/<skill-name>/SKILL.md` |

The same source states that Claude Code discovers project skills from the starting directory and parent directories up to the repository root, supports nested project skill directories as work moves into them, and can invoke a skill explicitly with `/skill-name` or select it from its description. Review the official page for current precedence, live-reload, enterprise, cloud, and synced-skill details.

Invocation depends on the installation scope documented by that source:

- Personal or project skills: `/business-direction`, or `/orchestrate` for the front door
- Plugin skill: `/grimoire:business-direction` (or `/grimoire:orchestrate` for the front door), because `grimoire` is the plugin name declared in this repository's `.claude-plugin/plugin.json`.

Those are Claude Code host rules. They are not canonical paths in this repository.

## Clone and copy this catalog

1. Clone or download `grimoire` to a location you control.
2. Read [`chains/business-direction.md`](../../chains/business-direction.md) to see the exact eight skill directories required by the complete chain.
3. Choose the personal or project Claude Code scope from the table above.
4. Copy each selected canonical directory from `skills/<skill-name>/` into the corresponding `<skill-name>/` directory at that scope. Preserve `SKILL.md` and any sibling resources, scripts, or assets.
5. In Claude Code, verify discovery through the skill list or invoke the personal/project chain entrypoint as `/business-direction`.

For a project-scoped installation, the resulting layout for one skill is:

```text
<your-project>/.claude/skills/business-direction/SKILL.md
```

For the complete chain, repeat the copy for all eight names in the manifest. Copying only a standalone-capable skill is sufficient only for that skill's documented standalone flow.

The plugin row describes a plugin's package layout, not another direct local-copy scope. To install every skill at once instead of copying directories, use the plugin route below.

## Install as a plugin

This repository is also packaged as a Claude Code plugin and publishes itself as a marketplace:

| File | Role |
|---|---|
| `.claude-plugin/plugin.json` | Declares the plugin name `grimoire`, its version, and its metadata |
| `.claude-plugin/marketplace.json` | Declares the marketplace `migliatti`, whose only plugin is this repository |

The plugin exposes the canonical `skills/` directory as-is, so a plugin install and a manual copy deliver the same instructions.

```shell
/plugin marketplace add Migliatti/grimoire
/plugin install grimoire@migliatti
```

Installed this way, every skill is namespaced by the plugin, so the chain entrypoint is `/grimoire:business-direction`. Anthropic's plugin workflow, including the `/plugin` interface and the `claude plugin` CLI, is documented on the official plugins page; consult it for the current install, update, and removal commands.

## Claude desktop app, for people who do not use a terminal

According to Anthropic's [plugin documentation](https://claude.com/docs/plugins/overview), accessed 2026-12-24, the plugins page of the app accepts a GitHub repository through **Add > Add marketplace**: enter `Migliatti/grimoire` and install `grimoire`. Then connect a folder for the business, so the plan and the to-do list are saved there, and just say what you need: Claude picks the skill from the request. Skills, agents and hooks are [listed as loading in Cowork](https://claude.com/docs/plugins/platform-support); plain chat may skip hooks and agents. This path has not been tested end to end here.

## Passive mode and swarm agents

A plugin install also loads:

- `hooks/hooks.json`: a `SessionStart` hook that runs `hooks/session-start.sh` with `sh` and adds the orchestrate gate to new, cleared, and compacted sessions. Disable the plugin to turn it off.
- `agents/swarm-peer.md` (Haiku, high effort) and `agents/final-critic.md` (Opus, low effort), listed as `grimoire:swarm-peer` and `grimoire:final-critic`.

A per-call model and the agent's `model` field both take precedence over `CLAUDE_CODE_SUBAGENT_MODEL`, according to the official [subagents documentation](https://code.claude.com/docs/en/sub-agents). Peers run `sh` and write inside `.grimoire/`, so expect permission prompts unless your settings allow those. Add `.grimoire/` to the project's ignore file. Do not add an allow rule for `swarm.sh`. `--check` accepts only a closed list of comparisons and never runs stored text, but the prompt is still your chance to see what a peer is doing, and the script writes and deletes files in the run folder you pass to it.

To try a local clone before publishing, add it as a marketplace by path:

```shell
/plugin marketplace add /absolute/path/to/grimoire
/plugin install grimoire@migliatti
```

A manual skill copy gets neither the hook nor the agents. To have passive mode anyway, add this line to your `CLAUDE.md`: `For every request, read and follow the orchestrate skill before anything else.`

## Updating

Pull or download the new catalog version, review the changes, and refresh the installed copies you selected. Claude Code's official documentation describes live change detection for existing local skill directories; if a top-level skills directory did not exist when the session started, restart Claude Code so it can watch it.

## Source and verification boundary

Verified source, accessed 2026-08-29:

- Anthropic, [Extend Claude with skills](https://code.claude.com/docs/en/slash-commands)

The source verifies Claude Code discovery paths and invocation behavior. The repository's copy procedure is a generic file operation derived from its canonical layout; no automated installer or broad cross-version compatibility claim is provided here.
