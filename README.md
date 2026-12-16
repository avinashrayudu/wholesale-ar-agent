# wholesale-ar-agent

An AI agent a consumer brand can hand its wholesale receivables to. Fixed rules decide every match, the agent explains the result to the founder, a validator checks every number the agent writes, and nothing changes in the books without a person's approval.

**All data here is synthetic.** Stores and amounts are invented.

## Why it exists

Wholesale brands keep four records that disagree: the accounting system, a payment tracker, the distribution partner's delivery sheet, and the bank. At a Brooklyn consumer brand, I reconciled 106 open store invoices that the books showed as $12,171.47 owed. Stores owed about $910. The rest had been collected and never recorded, never delivered, or refused. This repo rebuilds that work so a brand can hand it to an agent safely.

## How it works

```
brand exports (4 CSVs) -> arkit rules (code) -> result.csv + entries.csv + facts.json
                                                        |
                         agent (skill or API) reads facts.json, writes the founder brief
                                                        |
                         validator: every $ and count must come from facts.json -> PASS or withheld
```

| Part | What it does |
| --- | --- |
| `arkit/rules.py` | Seven matching rules (R1 to R7). No model makes a matching decision. |
| `arkit/outputs.py` | Proposed entries (apply payment, unapply and move, credit memo, store credit, short-pay write-off), all `needs_approval`, and the facts the agent may use. |
| `arkit/validate.py` | Rejects a brief with a number not in the tool results, a held item left out, or a claim that money moved. |
| `skills/wholesale-ar/SKILL.md` | The workflow as an agent skill (Claude Code). |
| `agent/run_api.py` | The same workflow headless over the Anthropic API with tool use: one send-back, then the brief is withheld. |
| `evals/run_evals.py` | Accuracy against answer keys, zero silent wrong answers as the hard gate, determinism, validator checks. Runs in CI on every push. |

## The rules

1. Delivery decides whether an invoice should exist. Never delivered or refused: credit memo.
2. A logged payment counts only if the bank shows it: exact store name in the memo, within $2, within 5 days.
3. Store names match exactly. "Elm St Market" is not "Elm Street Grocery".
4. A verified payment applies to an invoice within $3. If it was logged against the wrong invoice, it moves to the one invoice of that store that fits. Zero or two fits: a person decides.
5. A second payment for a paid invoice is a double payment and becomes store credit.
6. No bank deposit, no "paid". The founder asks the store for a remittance.
7. A deposit nobody logged is flagged for a person, never applied.

## Results (committed run, `make eval`)

| Brand | Invoices | Correct | Silent wrong | Same result on 5 reruns |
| --- | --- | --- | --- | --- |
| cocoa-north (answer key written by hand before the rules ran) | 20 | 20 | 0 | yes |
| maple-row-snacks (generated, seed 7, 8 planted case types) | 90 | 90 | 0 | yes |

Validator: the good brief passes; a made-up number, a missing held item and "I applied the payments" all fail.

The agent run in `runs/2026-12-16_cocoa-north/brief.md` was written by Claude in Claude Code following `SKILL.md`, then passed the validator. `agent/run_api.py` is tested with a scripted stand-in for the model (`tests/test_agent.py`); it has not yet been run against the live API.

## Run it

```
pip install -r requirements.txt
make demo    # rules + validator on cocoa-north
make eval    # all evals
make test    # agent loop tests, no key needed
ANTHROPIC_API_KEY=... make agent   # headless agent run
```

## Limits

- The answer keys were written by the same person who wrote the rules, so they test the failures I thought of. The real reconciliation is the stronger evidence.
- Not handled yet: marketplace payouts net of commission, one payment across several invoices, partial payments beyond a small tolerance, store-name aliases (needs a mapping table at onboarding), non-USD.
- Entries are proposals in a CSV, not posted to an accounting system.
