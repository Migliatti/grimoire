---
name: financial-planning
description: Use when defining a finance department section for a business direction, or when someone asks what to charge, whether an offer makes money or how much must be sold, including price, revenue model, unit economics, break-even, costs, taxes, capital, runway, and validation thresholds.
---

# Financial planning

## Role and boundary

Turn a business direction into a finance section. Consume the direction, prior Q&A when revising, distilled evidence entries, open gaps, and the persistent or standalone mode. Reply in the user's language.

`business-research` owns evidence acquisition and the evidence registry. This skill does not browse, invent citations, make strategy decisions for the user, or persist research.

## Phase 1: Review available evidence

Read the direction and prior answers. Start with **Evidence available**: evidence IDs and supported facts, then unresolved or conflicting evidence. Evidence supports decisions; it does not make them.

## Phase 2: Ask informed questions

Ask only unanswered, decision-relevant questions; in revision mode, ask only what changed. With someone starting a business, or when a saved working agreement (`founder.md`) exists, ask one question per message, in everyday words, with a suggested answer, and at most three in this section: the ones whose answer would change the plan most. Record the rest, and any "I don't know", as open gaps and go on. **Do not draft** a finance section until the **user answers** these questions.

- What revenue model is intended, and why does it fit the customer value and sales motion?
- What price is intended per unit, what does the customer pay for the alternative today, and has anyone paid this price?
- What does one unit cost, and which taxes and fees are charged on the price?
- Which costs are paid every month whatever is sold, and is the owner's pay among them?
- How many units are realistic in each of the first months, how many can be delivered at most, and how many hours does that take?
- What capital is available or required, and what constraints govern its use?
- What runway matters for the validation period?
- Which financial validation thresholds justify continuing, changing, or stopping?

## Phase 3: Identify material research gaps

List **Material research gaps** only when a verifiable unknown could materially change revenue model, unit economics, cost structure, capital need, runway, or threshold. For each, ask `business-research` for `mode: targeted` research with the question, decision impact, known Evidence IDs, and the result that would resolve it. Do not research user preferences, user decisions, or low-impact unknowns.

## Phase 4: Do the math

This department owns the price; Sales supplies willingness-to-pay signals. Cost sets the floor, the customer's alternative and the value delivered set the room above it. Treat a first price as a bet to test, not a conclusion, and leave the choice to the user.

Do not calculate by hand. Write the known inputs to a temporary JSON file and run `python3 scripts/unit_economics.py <file>` from this skill's directory; the top of the script lists the fields. It returns the contribution per unit (what is left of the price after the costs, taxes and fees of that sale), break-even, monthly result, cash needed, price floor, three bad-case scenarios and flags.

- Name every input as known, estimated or missing. If the script reports a missing input, ask for it or record a gap; never fill it in to get a result. When a figure cannot be known yet, a range the user accepts may be run at both ends, labelled as an assumption.
- Confirm tax treatment and rates with an official source or an accountant before relying on them.
- Keep money and time apart. If the owner is not paid in the fixed costs, say so and show the result per hour.
- Explain every flag in plain words with the smallest change that would fix it, and rerun to check that change.
- Without a way to run the script, use the same formulas and show each step: contribution = price × (1 − taxes and fees) − unit costs; break-even units = fixed costs ÷ contribution, rounded up.

## Phase 5: Draft the department section

Draft only after answers are available and requested research returned or was consciously deferred. Preserve this distinction:

```markdown
### Finance
**Decisions:** user choices on revenue model, capital, and financial thresholds.
**Evidence-backed facts:** statements supported by distilled evidence.
**Unit economics:** price, contribution per unit, break-even against planned volume and capacity, cash needed against capital, bad cases, and flags; or the inputs still missing.
**Estimates and assumptions:** costs, volumes, taxes, and runway with their basis.
**Unvalidated hypotheses:** economic beliefs still needing a test.
**Conflicts:** contradictory evidence or answers and their consequence.
**Evidence IDs:** IDs supporting the facts above.
**Validation actions:** measurements, owners, and thresholds for the next financial test.
```

## Revision mode

Compare new answers and evidence to the existing section. Preserve still-valid Decisions, ask only necessary follow-ups, mark superseded Evidence IDs, and surface Conflicts rather than silently overwriting them.

## Standalone mode

**Standalone mode** keeps the exchange in chat: ask questions, assess evidence, request targeted research if needed, then draft after answers. When the request depends on a material factual gap that your questions cannot resolve — a cost, a price, a rate, an adoption level, or a regulatory obligation — research it through `business-research` and cite the sources in the same response that carries your questions, instead of deferring every factual gap until answers arrive. Research and citations stay in the conversation; create no planning files.

## Common mistakes

- Drafting numbers before the user supplies a revenue choice and material constraints.
- Presenting a runway calculation or market-price estimate as an Evidence-backed fact.
- Asking `business-research` to decide a funding preference rather than research a material verifiable gap.
- Confusing the revenue model with the sales process.
- Calling the plan profitable while leaving out taxes, fees or the owner's own pay.
