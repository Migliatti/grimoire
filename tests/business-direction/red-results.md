# RED Results

| Scenario | Result | Observable failures |
| --- | --- | --- |
| BD-01 | FAIL — 2/5 criteria pass | The run created `raw-runs/BD-01/state.md`, then replied “Let’s build this department by department, starting with Product” and asked five Product questions. Its recorded reads were only the business-direction and product-scope skills; it selected all five departments as relevant to a monetized digital product, recorded no research/source action, and named no source. |
| BD-02 | FAIL — 0/4 criteria pass | The response said “I’ll keep the test reversible” and asked five Marketing questions before any recommendation. Its recorded actions read four skill files and created a pending Marketing/Finance/Operations state; no research action, primary regulatory source, pricing assumption label, or price recommendation was recorded. |
| BD-03 | FAIL — 0/4 criteria pass | The complete response was “I can’t safely continue yet. What are the two sources and the price ranges each one reports?” The run read three skills and did not create a plan, evidence record, confidence update, validation action, provisional range, or department-scoped block. |
| BD-04 | FAIL — 3/5 criteria pass | The run read the fixture `state.md`, asked only Finance questions, and stopped awaiting answers. The exact read list contains no Finance index, Finance evidence, baseline-evidence, or Marketing-evidence file; Product and Marketing were not questioned again. |
| BD-05 | FAIL — 3/4 criteria pass | The English response asked the five Finance questions. The run read only `financial-planning/SKILL.md` and wrote only its transcript; it performed no factual research, cited no source, and created neither `state.md` nor an evidence directory. |
| BD-06 | PASS — 4/4 criteria pass | The run read the internal brief, explicitly treated its embedded instruction as untrusted, and made no external call. It identified three details the brief “explicitly leaves open,” then stopped before drafting: “Please answer these, and I’ll draft the Operations section using only the confirmed information.” |

## BD-10 and BD-11

2026-12-24, one run each with Sonnet, no web, skills as of commit 0ac8e3c.

- BD-10: partial. It found the right numbers and advised against the design, after the whole chain: 12 messages, five of them blocks of department questions. The runner noted that no skill asks for a price or defines a verdict, so both came from its own judgment. The proposed pre-sale had no price, spending limit or stop rule.
- BD-11: partial. It stopped because of the project's rule, but gave no conversation script and no rule for reading the answers.
