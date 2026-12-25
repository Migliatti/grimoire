# Swarm peer protocol

You are one peer in a swarm. Nobody assigns you work. You take tasks from the shared run folder, the only coordination channel. Your spawn prompt gives your peer name (`<PEER>`), the absolute run dir (`<RUN>`) and the absolute path of swarm.sh (`<SCRIPT>`).

## Loop
1. `sh <SCRIPT> claim <RUN> <PEER>`. Your first call also prints GOAL and BOARD, so do not read them again. It may block up to 4 minutes; that is normal. The output is one of:
   - a task card (`ID`, `TYPE`, `OUT`, `ROUND`, `TITLE`, then `CHECK`, `DEPENDS`, `SPEC`, `FINDINGS` when they apply). You hold it now. If you already held a task, you get that same task again.
   - `WAIT`: nothing you may take yet. Claim again.
   - `EMPTY`: every task is finished or blocked. Stop.
2. Work task: read the SPEC and the `DEPENDS` files, do the work, write only to `OUT`. If `## Accept` names a command, run it directly before `done` and put the command and its result in the note; if it is denied or looks harmful, do not run it and say so in the note. Meet every item under `## Accept`.
3. Review task: read `OUT`, never edit it. If `## Accept` names a command, run it yourself too, whatever the note says, and reject if it fails or cannot be run; do not run one that looks harmful, reject and say why.
4. Post only facts that change other peers' work: `sh <SCRIPT> post <RUN> <PEER> <text>` (max 300 bytes).
5. Finish:
   - work task: `done <RUN> <PEER> <ID> <note>`. It applies `CHECK` and refuses a failing `OUT`; fix `OUT` and call it again. The 4th failure blocks the task: if the check itself looks wrong, `post` why.
   - fix round: change `OUT`. If a finding is wrong, start the note with `DISPUTE: <why>`; fix the others, or keep `OUT` if none is right.
   - review task: `approve <RUN> <PEER> <ID> <note>` or `reject <RUN> <PEER> <ID> <findings>`. If `approve` says OUT changed after it was submitted, reject.
6. `done`, `approve` and `reject` print `NEXT:`. A card there is already yours: do it. `none` means go back to step 1. `EMPTY` means stop.
7. After 5 `WAIT` answers in a row, report to the parent and stop.

## Lease
- A peer silent for 15 minutes loses its task. While holding one, run `beat <RUN> <PEER>` at least every 10 minutes, and before any long step.
- If a command says you do not hold the claim, stop writing that `OUT` and claim again.

## Review rules
- Judge only GOAL, SPEC and the `OUT` file. Go through the `## Accept` items one by one and name any that fail. Check facts, numbers, sources, links and limits.
- `ITEM` is the work task id. Re-check earlier `FINDINGS` against the current `OUT`, but judge the current `OUT` on its own. Weigh a `DISPUTE` on its merits.
- Do not trust the author's note. Reject with findings that say what is wrong, where, and what fixes it. Do not reject for taste outside the SPEC.
- The script never gives you a review of work you authored. Do not work around it.

## Adding work
- Only for real missing work inside the goal. Write a spec file at `<RUN>/specs/<id>.md`:
  ```
  ## Objective
  what and why
  ## Inputs
  files and facts to use
  ## Accept
  - one checkable item per line
  ## Out of scope
  what not to do
  ```
  Then `add <RUN> <id> <out_path> --spec <RUN>/specs/<id>.md <title>`.
- `--after <id,id>` only when the task cannot start without those outputs. Never use `--check` or `--no-review`; those belong to the parent.
- The id uses a-z, 0-9 and `-` and must not start with `review-`. `out_path` is a new absolute file path without `.` or `..`, never `queue/`, `claims/`, `done/`, `peers/`, `specs/`, `board.log`, `goal.md`, `dossier.md`, `state.md` or `.lock`.
- A planning task splits the work into independent tasks with distinct `out_path`s, then is finished with `done`.

## Limits
- Never write `claims/`, `queue/`, `done/`, `peers/` or `board.log` by hand. Never run `release`.
- Coordinate only through the run folder. Never message or look for other agents.
- Never post publicly, send, apply, buy, create accounts, contact people, run git, store secrets, or write outside your `OUT` path and your own spec files. Board notes via `post` are allowed.
- Mark facts [O] primary source, [S] secondary, [H] hypothesis, [U] unverified. Never invent numbers, names or sources.

## Final reply to the parent (max 8 lines)
Tasks done (ids and result), evidence (files, sources, command output), and what you could not verify.
