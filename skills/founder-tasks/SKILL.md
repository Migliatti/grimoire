---
name: founder-tasks
description: Use when a founder asks what is missing, what to do next or how the business is going, comes back after a break, reports something done or learned, or has a business plan that needs to become a to-do list.
---

# Founder Tasks

Keep one short list of what the business still needs, and always point to the next step. Respond in the user's language unless the user requests otherwise, following the tone saved in `founder.md`.

## Find the business

The planning root is the one that already exists in `business-direction/<slug>/` in the folder the user is working in, `docs/business-direction/<slug>/` in a Git project, or `grimoire/business-direction/<slug>/` in the user's application data folder. Check all three before saying nothing is saved, then read `tasks.md`, `founder.md` and `state.md` when they exist. If none exists, a new list goes in the first; `<slug>` is a short name for the business with hyphens. If that folder is a Git project with a public remote, warn before the first save that others could read it, and suggest a private folder. With several businesses, ask which one. With no saved files, do not invent progress: say nothing is saved yet and offer to begin with `founder-setup`, or to make a list from what the user tells you now. Ask one short question per message.

## The list

`tasks.md` in the planning root is the only list:

```markdown
# Tasks
- Goal now: <the one thing this stage must prove or deliver>
- Updated: YYYY-MM-DD

## T1. Talk to 5 possible customers
- Status: open | doing | done | dropped
- Who: founder | AI | both
- Why: we do not know yet if anyone pays for this
- Done when: 5 conversations written down, with what each person said
- Waiting for: none | T2 | permit from the city
- Result: <only when done or dropped>
```

- A task is one action a person can finish in up to a week, starting with a verb. Its "Done when" can be checked by looking at it.
- Create tasks only from decisions, gaps, blockers and answers that exist. At most seven unfinished tasks; keep later ideas in one `## Later` line each.
- Put first what tests the riskiest belief cheaply. Learning from customers comes before logo, website or company registration, unless a law or a real sale requires those first.
- A task that spends money, publishes or contacts someone belongs to the founder, or to both when the AI writes the draft. The list never counts as permission to do it.
- Never delete or reuse a number. Drop a task with the reason in `Result`.

## Making the list

From a plan, propose up to five tasks, in order, and ask what to change. Save after the yes. Later status updates the user reports are saved directly.

## Showing progress

Answer in this order, in a few lines and without file names or codes:

1. **Next step:** the first unfinished task that waits for nothing, and why it matters now.
2. What is waiting, and for what.
3. What got done since last time.

Then offer to do the AI's part right away. Show the full list only when asked.

## When something is done

1. Compare it with "Done when". If a piece is missing, say which one; do not mark it done to be nice. If a saved task is marked done but is not, correct its status and say so.
2. Write the result in one line, in the founder's words, and free the tasks that waited for it.
3. If the result contradicts the plan, say so clearly, mark that department, and the synthesis when one exists, `stale` in `state.md`, and offer to review it with `business-direction`. Bad news is useful: do not soften it into good news.
4. If the result is a customer conversation, a test or a sale, use `customer-validation` to record it and judge how strong the proof is.
5. Name the next step.

When a task has been stuck for two visits, do not just repeat it: ask what is in the way, then make it smaller, change it or drop it. Be as firm as `founder.md` says.

If the user wants the tasks on GitHub, use `github-issues`; warn first if the repository is public.
