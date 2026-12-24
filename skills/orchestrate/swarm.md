# Swarm procedure (levels 2 and 3)

`<skill>` is this skill's absolute directory. The script is `<skill>/scripts/swarm.sh` (POSIX `sh`, macOS and Linux) and the peer rules are [`PROTOCOL.md`](PROTOCOL.md). If the script cannot run or agents cannot be opened, run the roles as sequential passes and report that they were not independent.

## Run folder

`.grimoire/tasks/<slug>/` at the root of a Git project, never committed. Outside Git, use `grimoire/tasks/<slug>/` in the user data directory (`%LOCALAPPDATA%`, `~/Library/Application Support`, or `${XDG_DATA_HOME:-~/.local/share}`).

- `goal.md`: request, acceptance criteria, output paths, limits. Written by the main agent; every peer reads it.
- `queue/`, `claims/`, `done/`, `board.log`: managed only by the script.
- `state.md`: a `Status:` line holding exactly one of `drafting`, `in review`, `in critique`, `approved`, `blocked`, plus a short run log.
- `dossier.md`: for the final critic only.

State lives in these files, not in the chat.

## Your role

Only seed the queue, open peers, wait, run the final gate, do external actions and talk to the user. Never assign a task to a specific peer, relay messages between peers, or edit their results.

## Seed

`sh <script> init <run>`, then `add <run> <id> <out_path> --spec <file> [options] <title>` for work tasks with distinct absolute out paths. The spec has `## Objective`, `## Inputs`, `## Accept` (one checkable item per line) and `## Out of scope`. Or add one planning task that the peers split. At most 12 tasks. Give peers file paths and only the inputs they need, never pasted content.

- `--check` when one of the built-in checks proves part of the result: `max-lines:<n>` or `contains:<text>` (literal, one line). `done` always refuses a missing or empty file. It never runs commands. When the proof needs a real command, such as a test suite, name the command in the spec's `## Accept`; the author and the reviewer each run it directly, under the host's normal permissions.
- `--no-review` only for mechanical tasks whose check fully proves them. Anything that needs judgement keeps peer review. The final critic always runs.
- `--after <id,id>` only when the request really needs order.

## Spawn

2 to 4 peers, as set by the level, in the background and fresh for every run: never resume a peer from an earlier swarm and never fork the conversation. Name them by round (r1-p1, r1-p2, then r2-p1); a replacement gets a new name. Use agents of type `swarm-peer` when the host provides it, otherwise the `economy` profile at high effort. Every peer gets the same prompt except the name:

```text
You are peer <name>. Read <skill>/PROTOCOL.md and follow it. Run dir: <run>. Script: <skill>/scripts/swarm.sh.
```

Peers review each other: `done` creates the review task, and the script never lets a peer review work it authored. A peer silent for 15 minutes loses its task.

## After the peers exit

Run `status`. If any item is still open, awaiting review, claimed or reserved, `release <run> <id>` each claimed or reserved one (for a review claim, `review-<id>`), then open fresh peers once: two if any item is open or was claimed, one if only reviews are left. If items are still unfinished, show CHANGED after approval, or are BLOCKED, set `Status: blocked` and tell the user.

## Final gate

Write `dossier.md` and run the final critic as `SKILL.md` describes. On rejection, append the findings to `goal.md` and `dossier.md`, add one fix task with a new id and a new versioned out path, and open a fresh swarm. At most 2 such retries; then `Status: blocked` and tell the user what blocks it.

## Measure

The estimate is rough. After the run, record what it really cost where the host exposes it (for Claude Code transcripts: `python3 <skill>/scripts/usage.py <session-directory>`), and append date, peers, estimate, actual and usage meter before and after to `.grimoire/tasks/_token-log.md`. If it cannot be measured, say so.
