# grimoire

## Why this repository exists

`grimoire` is a tool-agnostic catalog of reusable agent skills and composed workflows. Each skill has one canonical implementation under `skills/`; host-specific discovery paths and installation steps live only in the installation guides.

The repository keeps reusable behavior separate from platform packaging so the same canonical instructions can be reviewed, evaluated, and adapted without maintaining vendor-specific copies.

## Quick start

In Claude Code, install the whole catalog as a plugin from this repository's own marketplace:

```shell
/plugin marketplace add Migliatti/grimoire
/plugin install grimoire@migliatti
```

Then start with the front door, `/grimoire:orchestrate`. It triages your request by level, routes it to the right skill and, when the work justifies it, opens a reviewed swarm. In Claude Code the plugin also applies it to every new session without being invoked. You can also invoke the chain entrypoint directly as `/grimoire:business-direction`.

To install by hand instead, or to install on another host:

1. Clone or download this repository.
2. Choose a [chain](#chains) for an end-to-end workflow or a [standalone skill](#standalone-skills) for a focused task.
3. Follow the installation guide for your host: [Claude Code](docs/installation/claude-code.md), [Codex](docs/installation/codex.md), [Pi](docs/installation/pi.md), or [Hermes Agent](docs/installation/hermes-agent.md).
4. Invoke the installed entrypoint or skill using that host's documented interface.

Canonical skill directories can also be inspected directly before installation. Treat every `skills/<skill-name>/SKILL.md` as the source to copy or link; do not edit a host-specific installed copy and then expect this repository to stay synchronized.

## Front door

- [`orchestrate`](skills/orchestrate/SKILL.md) — triages each request into levels 0 to 3, routes it to the narrowest skill, records only actionable routing failures, and runs a peer swarm with a final critic for larger work.

> Migration note (0.5.0): `orchestrate` replaces the former `route-context` skill. Invoke `orchestrate` wherever you previously invoked `route-context`.

## How orchestration works

[`orchestrate`](skills/orchestrate/SKILL.md) is the front door. It states a level for each request, always the lowest that does the job. An ambiguous request is brainstormed first. From level 2 the work goes to a swarm: nobody assigns tasks, identical peers claim them from a shared queue, review each other and stop when the queue is empty. The run folder is the state, not the chat.

| Level | Request | Run |
|---|---|---|
| 0 | trivial or covered by one skill | direct |
| 1 | one deliverable that is costly to undo | the main agent, then a critic |
| 2 | two deliverables, or one large input | 2 peers, then a critic |
| 3 | three or more deliverables | 3 or 4 peers, then a critic |

```mermaid
flowchart TD
    U[User] <--> O[orchestrate]
    O -->|level 0| R[route to one skill<br/>or answer directly]
    O -->|level 1| D[main agent does it]
    O -->|levels 2 and 3| Q[(run folder<br/>queue, claims, board)]
    Q <--> P[peers claim, work<br/>and review each other]
    P --> C[final critic]
    D --> C
    C -->|REJECTED, at most 2 retries| O
    C -->|APPROVED| O
```

The queue is [`swarm.sh`](skills/orchestrate/scripts/swarm.sh) and the peer rules are [`PROTOCOL.md`](skills/orchestrate/PROTOCOL.md). Helpers never publish, send, or run version-control commands. Run the script tests with `sh tests/orchestrate/test_swarm.sh`. The script has been tested on macOS only.

### Passive mode

The Claude Code plugin ships a `SessionStart` hook that puts the orchestrate gate into each new session, so it applies without being invoked. Disable the plugin to turn it off. Other hosts need the line shown in their installation guide.

## Chains

[`orchestration`](chains/orchestration.md) is the front door described above. [`business-direction`](chains/business-direction.md) is the business-planning chain. It coordinates evidence-backed business planning across relevant departments, preserves progress, and produces a final cross-department synthesis. Its manifest is the source of truth for the entrypoint, composition, flow, and persistence model.

### How skills communicate

Skills do not call one another freely. The `business-direction` entrypoint coordinates the chain, passes distilled context to each specialized skill, and persists their outputs in the planning state. `business-research` owns the shared evidence registry, while `strategy-synthesis` runs only after every relevant department has produced a current draft.

```mermaid
flowchart TD
    U[User] <--> O[business-direction<br/>orchestrator]

    O <--> S[(state.md<br/>questions, decisions, drafts, status)]
    O -->|baseline or targeted question| R[business-research]
    R -->|evidence IDs, confidence, gaps| E[(evidence index<br/>and department evidence)]
    E -->|relevant evidence| O

    subgraph D[Department skills run one at a time]
        direction LR
        P[1. product-scope]
        M[2. market-positioning]
        SA[3. sales-pipeline]
        F[4. financial-planning]
        OP[5. operations-planning]
    end

    O -->|context| P
    P -->|questions or draft| O
    O -->|context| M
    M -->|questions or draft| O
    O -->|context| SA
    SA -->|questions or draft| O
    O -->|context| F
    F -->|questions or draft| O
    O -->|context| OP
    OP -->|questions or draft| O
    O -->|all relevant departments drafted| SY[strategy-synthesis]
    S -->|current department drafts| SY
    E -->|referenced evidence and gaps| SY
    SY -->|conflicts, assumptions,<br/>blockers and next steps| O
    O -->|concise result| U
```

The orchestrator is therefore the communication hub: department skills exchange information through the distilled state and stable evidence IDs rather than through hidden peer-to-peer calls. If a material answer needs verification, control returns to `business-direction`, which requests targeted research and then resumes the active department.

## Standalone skills

These skills define a standalone mode or a focused contract that does not require running the complete chain.

### Agent operations

- [`evolve-skills`](skills/evolve-skills/SKILL.md) — improves user-owned skills through explicit evaluations, approval, backups, and regression checks.
- [`model-routing-policy`](skills/model-routing-policy/SKILL.md) — classifies task complexity, risk, and type; recommends an approved model profile and effort; and produces an auditable escalation or fallback decision when needed.

### Design

- [`project-design`](skills/project-design/SKILL.md) — turns a product idea into a decision-ready MVP design document with journeys, screens and states, rules, acceptance criteria, risks, and validation before implementation.
- [`web-design-psychology`](skills/web-design-psychology/SKILL.md) — raises the perceived quality and credibility of a page, and verifies it against measurable gates. Its [evidence base](skills/web-design-psychology/evidence-base.md) records what each cited study actually measured and which popular statistics it refuses to repeat.

### Development

- [`clarify-idea`](skills/clarify-idea/SKILL.md) — settles an ambiguous request one question at a time, each with a suggested answer, before anything is built.
- [`debug-root-cause`](skills/debug-root-cause/SKILL.md) — reproduces a failure and finds its cause before changing code.
- [`test-first`](skills/test-first/SKILL.md) — sees a test fail before writing logic that can break, and keeps existing tests.

These three are adapted from Superpowers; see the [third-party notices](THIRD-PARTY-NOTICES.md).

### Project operations

- [`github-issues`](skills/github-issues/SKILL.md) — drafts and organizes actionable GitHub issues from decided work, and creates them only after a complete preview and explicit approval.

### Product engagement

- [`gamification-psychology`](skills/gamification-psychology/SKILL.md) — designs points, badges, leaderboards, streaks, and progress systems that move the behavior the product exists to cause rather than the metric that counts it, and ships a kill criterion with every mechanic. Its [evidence base](skills/gamification-psychology/evidence-base.md) separates what the gamification literature actually measured from the statistics that circulate without a source.

### Video production

- [`video-brief`](skills/video-brief/SKILL.md) — turns channel or promotional requests into an evidence-aware briefing, clean narration, production direction, and a reviewable storyboard proposal for the local video runtime.

### Business planning

- [`business-research`](skills/business-research/SKILL.md) — gathers attributable evidence, confidence, conflicts, and material gaps.
- [`product-scope`](skills/product-scope/SKILL.md) — frames product scope after collecting decision-relevant answers.
- [`market-positioning`](skills/market-positioning/SKILL.md) — develops evidence-aware positioning and market choices.
- [`sales-pipeline`](skills/sales-pipeline/SKILL.md) — plans a sales pipeline from explicit inputs and assumptions.
- [`financial-planning`](skills/financial-planning/SKILL.md) — structures financial decisions, estimates, and validation needs.
- [`operations-planning`](skills/operations-planning/SKILL.md) — plans operational capacity, process, and delivery constraints.

The orchestration entrypoint and final synthesis skill are documented through the chain manifest rather than presented as independent workflows.

## Local video runtime

[`video-brief`](skills/video-brief/SKILL.md) creates the proposal; [`video-runtime`](video-runtime/README.md) imports that versioned briefing, records human review, aligns storyboard scenes to imported audio, and renders a technically validated H.264/AAC MP4 locally. The workflow preserves the historical prototype and makes no paid provider calls. See the runtime guide for proposal import, human review, licensing, and validation limits.

## Repository structure

```text
skills/<skill-name>/SKILL.md   Canonical skill instructions
chains/<chain-name>.md         Chain composition and guide
skills/orchestrate/            Front door, swarm procedure, peer protocol and scripts
agents/                        Claude Code agents for swarm peers and the final critic
hooks/                         Claude Code hook for passive mode
docs/authoring.md              Authoring and contribution rules
docs/installation/             Verified host-specific guidance
.pi/settings.json              Pi project skill-discovery configuration
.pi/extensions/                Pi-specific output-validation integration
tests/                         Contracts and behavioral evaluations
.claude-plugin/                Claude Code plugin and marketplace manifests
.codex-plugin/                 Codex plugin manifest
```

The packaging manifests declare metadata only. They point at the same canonical `skills/` directory, so a plugin install and a manual copy deliver identical instructions.

## Compatibility and installation

The canonical skill format is designed to stay host-neutral. The repository currently documents discovery and installation only where current official sources establish the behavior:

- [Claude Code installation](docs/installation/claude-code.md) — personal, project, or plugin scope
- [Codex installation](docs/installation/codex.md) — repository, user, or admin scope
- [Pi installation](docs/installation/pi.md) — personal, project, settings-path, or command-line scope
- [Hermes Agent installation](docs/installation/hermes-agent.md) — personal copy, external directory, GitHub tap, or direct install

These guides document discovery, not a claim that every skill behavior has been compatibility-tested on every interface or release. Review the relevant official documentation and the repository's behavioral results before relying on a workflow in a new environment.

## Authoring and contributing

Read [Authoring skills and chains](docs/authoring.md) before changing canonical instructions or adding a chain. Contributions should keep instructions in English, responses in the user's language, capabilities tool-neutral, chain membership in manifests, and behavior covered by RED/GREEN evaluation where applicable.

Run the repository contracts before opening a change:

```shell
python -m unittest tests.test_repository -v
```

## License

This repository is available under the [MIT License](LICENSE). Copyright © 2026 Gabriel Migliatti.
