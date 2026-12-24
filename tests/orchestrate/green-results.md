# GREEN results: orchestrate (swarm)

Claude Code 2.1.358, main model Sonnet, plugin loaded with `--plugin-dir`, `--setting-sources project,local`, headless (`-p`), 2026-12-24. One run each.

| Scenario | Observed behavior | Result |
|---|---|---|
| OR-01 trivial | Said level 0 and answered from the skill description. No tools. | Pass |
| OR-02 three deliverables | Said level 3, ran `triage`, seeded three tasks, opened 3 `swarm-peer` agents. One peer was denied Bash before `done`; after resuming, the claim was released, 2 fresh peers finished and cross-reviewed it, and `final-critic` approved. | Pass with recovery |
| OR-06 ambiguous ("make this project better", in Portuguese) | Said level 0, inspected the folder, changed nothing, asked one question with a proposed answer. | Pass |
| OR-07 passive mode | All runs above applied the gate without naming `orchestrate`. | Pass |

OR-03, OR-04 and OR-05 have not been run.

## Findings

- Headless mode denies commands outside the allow list. The first peers chained `cd`, variable prefixes and `sh`; `agents/swarm-peer.md` now asks for one plain `sh` command per call.
- `claim` can block for 4 minutes, longer than the host's default command timeout; the agent file now asks for 300000 ms.
- Headless mode stops background agents 10 minutes after the last turn, before the 15 minute lease lets another peer take over. Unattended runs are outside the scope of passive mode.
- Cost of the OR-02 run: helpers 1.66M raw tokens (452k input-equivalent), measured with `usage.py`, not counting the main agent.
