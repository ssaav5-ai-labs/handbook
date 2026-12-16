---
type: runbook
title: Operating reviews - weekly scorecard, monthly ops review, quarterly maturity review
description: The review cadence that measures maturity progress and decides what to mature next - inputs, decision rules, outputs and who prepares what at each wave.
domain: operating-model
tags: [operating-model, continual-improvement, maturity, roadmap, itil, dmaic, scorecard]
status: active
created: 2026-12-16
updated: 2026-12-16
visibility: public
reuse: portable
related: [index.md, roadmap.md, reference-function-catalog.md, ../../patterns/dmaic-for-agent-functions.md, ../../decisions/0045-run-the-lab-as-agent-teams-by-function.md]
---

# Operating reviews

Function **CI-01** (measurement and reporting) names three reviews; this page is how they run. Together they answer two questions: *are we getting more mature?* and *what do we mature next?* The [roadmap](roadmap.md) is the default answer to the second; these reviews keep it honest.

| Review | When | Time | Answers | Output |
|---|---|---|---|---|
| **Weekly scorecard** | Monday, posted by Hermes | 5 min | Is anything off? | A reaction or reply per signal; a DMAIC project or problem record when a control-chart rule fires |
| **Monthly ops review** | First Monday of the month | 30 min | Is the current wave on track? What do we improve this month? | Journal entry `YYYY-MM-DD-ops-review.md`; up to three improvement items picked |
| **Quarterly maturity review** | First week of Jan, Apr, Jul, Oct | 60-90 min | Which levels moved? What is the next wave, and in what order? | A PR updating the catalogue's current levels and the roadmap, cross-model reviewed (ADR-0046); a journal entry |

## Weekly scorecard

Read-only. Numbers come from `ops_metrics` (wave 1); the verdict paragraph is a model's, the numbers never are. React only to signals: a missed gate, a KPI outside its control limits, a new high risk, spend over budget. No signal, no work.

## Monthly ops review

**Pre-read** (prepared for me, see [who prepares it](#who-prepares-the-pre-read)):

1. The last four scorecards, as run charts.
2. The current wave: build tasks done, observation window days left, each gate criterion met or not.
3. The risk register (CI-03): new, changed and overdue risks.
4. The improvement backlog: open DMAIC projects, problem records, run-review follow-ups.
5. Spend against the gateway key budgets.

**Decide:**

- Keep, adjust or pause the current wave plan. A missed gate follows [When a gate fails](roadmap.md#when-a-gate-fails).
- Pick **at most three** improvement items for the month with the [priority rules](#how-to-pick-what-is-next). Everything else stays in the backlog.

## Quarterly maturity review

1. **Reassess** every function's current level against the [maturity scale](index.md#maturity-scale). A level counts only with linked evidence (a run, PR, chart or game-day score); a level can go down, and that is recorded.
2. **Gap list:** target level minus current level per function, with the evidence for each.
3. **Look back:** did the last quarter's waves and improvement items move the KPIs they were meant to? Anything that didn't becomes a DMAIC project or is dropped.
4. **Decide the next quarter:** confirm or reorder the next wave, or swap functions between waves, using the priority rules.
5. **Record:** one PR that updates the catalogue's "Current" column and the roadmap, plus a journal entry. A change to an ADR-0045 decision (teams, owners, the scale) needs a new ADR instead.

## How to pick what is next

In this order:

1. **Finish what is open.** One wave in build and one in observation at most. The open wave's gate comes before anything new.
2. **Triggers jump the queue:** an open SEV1 or SEV2 problem, a critical security finding, a credential expiring within 30 days, a failed gate, or a KPI out of control for three weeks.
3. **Otherwise score each candidate** function or item from 1 to 5 on:

    | Factor | Source | Weight |
    |---|---|---|
    | Risk reduced | Risk register | 3 |
    | Toil or intervention minutes saved | Scorecard | 2 |
    | Unlocks other work | Roadmap dependencies | 2 |
    | Maturity gap | Catalogue | 1 |

    **Priority = weighted sum ÷ effort in weeks.** Highest first. The score informs the call; it doesn't make it.

4. **Respect the ceilings.** One level at a time per function, never above ADR-0038's ceiling for its layer, and nothing on the always-human list moves.
5. **I decide.** Agents prepare the evidence and a recommendation; the choice and its reason go in the journal.

## Who prepares the pre-read

| From | Weekly | Monthly | Quarterly |
|---|---|---|---|
| Now (before wave 1) | — | Claude, in a thread, from the handbook and GitHub | Claude, the same way |
| Wave 1 | `ops_scorecard` via Hermes | Scorecards plus a Claude summary | Claude, using `ops_metrics` data |
| Wave 5 | Same | Improvement crew drafts it | Improvement crew drafts the gap list and a ranked proposal; Claude reviews; I decide |

## First dates

- **Quarterly, January 2027:** a short one. The baseline levels were set on 2026-12-15, so it confirms wave 1 and the order of waves 2 and 3.
- **Monthly, from the first Monday after wave 1 has four scorecards.** Until then, the wave-1 playbook's checkpoints serve as the monthly review.
