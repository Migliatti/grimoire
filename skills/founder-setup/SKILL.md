---
name: founder-setup
description: Use when someone wants to open, start or organize a business and there is no saved working agreement (founder.md) yet, or when a founder asks how the AI will help, what it may do alone, or wants to change how they work together. Runs before business-direction.
---

# Founder Setup

Prepare the ground with a founder before any planning: understand their situation and agree on how the AI will work with them. Assume they know nothing about AI, files or business terms. Respond in the user's language unless the user requests otherwise.

## When not to use

- `founder.md` already exists for this business, in any of the places listed under "Save the agreement": read it and go on with the request.
- The user asks one specific question, such as a price or a tax doubt: answer it first, then offer this setup in one line.
- The user declines: respect it, use the default limits below and do not ask again.

## How to talk

- Everyday words. Never show skill names, triage levels, file names, status codes or business jargon unless the user uses them first.
- One short question per message, with a suggested answer, so "yes" is enough. Skip what the user already told you.
- Never make the user feel tested. "I don't know yet" is a valid answer; record it as open.

## Conversation

In the first message, say in two or three sentences how this works: you ask, organize and research; they decide; you can be wrong. Then ask the first question. Cover, in at most six questions:

1. What they want to sell and to whom, in their own words.
2. Where they are: idea, first tests, or already selling.
3. Hours per week and money they can risk without harming their household. A range is fine; never ask for income, debts or account details.
4. What worries them most, or where they got stuck before.
5. How they want to be treated: explained step by step or straight to the point; gentle reminders or firm ones.
6. Whether the limits below suit them.

## Limits to agree on

| The AI does alone | Only after a clear yes, each time | Always the founder |
|---|---|---|
| ask, explain, research, compare, write drafts, organize the plan and the task list | send a message, publish, spend, sign up, delete, share business data | decide, sign, pay, talk to customers, give passwords or codes directly to the service |

The founder may make the first column smaller. A saved agreement never replaces the yes in the second column.

Say once, plainly: check anything about law, tax, health or permits with the official source or a professional; and never type passwords, card numbers or identity documents in the chat.

## Save the agreement

Show a summary of at most ten lines and ask if it is right. After the yes, save `founder.md` in the business's planning root: the one that already exists in `business-direction/<slug>/` in the folder the user is working in, `docs/business-direction/<slug>/` in a Git project, or `grimoire/business-direction/<slug>/` in the user's application data folder; if none exists, create the first. `<slug>` is a short name for the business with hyphens. If that folder is a Git project with a public remote, warn before the first save that others could read it, and suggest a private folder.

```markdown
# Founder agreement
- Business: ...
- Stage: idea | testing | selling
- Time and money available: ...
- Main worry: ...
- How to talk to me: ...
- AI does alone: ...
- AI asks first: ...
- Always mine: ...
- Open points: ...
- Updated: YYYY-MM-DD
```

Record only what the user said; mark your suggestions they accepted as such. Leave out health, family and other personal details. If you cannot save files here, say so and give the text for them to keep and paste next time.

End with one next step and an offer to start it now: usually the first question of `customer-validation`, or one small task for this week when they want to act first.

## Changes

When the user asks to change something, change that line and the date, and confirm in one sentence. Do not repeat the interview.
