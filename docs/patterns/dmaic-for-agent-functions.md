---
type: pattern
title: DMAIC for agent functions
description: Improve an agent-run operational function the Six Sigma way - an operational definition, a baseline, a control chart that opens the project, root cause from data, improvements as gated PRs, and a control rule in Git.
domain: operating-model
tags: [six-sigma, dmaic, continuous-improvement, control-charts, agents, sre]
status: draft
created: 2026-12-15
updated: 2026-12-15
visibility: public
reuse: portable
related: [../decisions/0045-run-the-lab-as-agent-teams-by-function.md, ../decisions/0044-skills-learn-through-gated-prs-with-slack-hitl.md, ../decisions/0041-chaos-game-days-score-and-improve-agents.md, ../domains/operating-model/index.md]
blog: candidate
---

# DMAIC for agent functions

## Problem
Agent teams get "improved" by whoever last read a bad transcript: a prompt is tweaked, a skill grows a paragraph, and nobody can say whether things got better, worse or just different. Retros produce lists, not measured change. With agents doing the work, the improvement loop itself has to be explicit, or it becomes prompt churn.

## Approach
Run every improvement as a small DMAIC project, with agents doing the analysis and a human as champion.

1. **Define.** One sentence problem, the function card it belongs to, the customer (who suffers), and the KPI with an **operational definition**: unit, what counts as a defect, data source, window. Example: "Defect = an alert that led to no action within 24 h; unit = alert; source = Grafana history + Hermes threads; weekly".
2. **Measure.** A baseline computed by code, never estimated by a model. For weekly lab data use an individuals (XmR) chart; for repeated experiments (game days) use the per-cycle scores. Check the measurement itself (does the job count the same alert twice?) before trusting it.
3. **Analyze.** Pareto of defects by cause or signature, then a fishbone or 5 whys on the top bar, each claim linked to a trace, log or PR. An agent drafts this; the human challenges it.
4. **Improve.** Change one thing at a time as a PR through the normal gates (skill, prompt, alert rule, runbook, code). Where possible prove it in a controlled run first: a game-day replay with the same faults is the lab's designed experiment.
5. **Control.** The KPI's target and control-chart rule go into Git as an alert or a scorecard check, the function card is updated, and the project closes only when the chart shows the shift holding for several periods.

Triggers that open a project: a point outside the control limits, a run of points on one side of the centre line, a KPI missing its target for several weeks, or a game-day score that drops.

## Where I used it (links)
- Planned as the lab's continual-improvement function (CI-02): [ADR-0045](../decisions/0045-run-the-lab-as-agent-teams-by-function.md), [roadmap wave 5](../domains/operating-model/roadmap.md#wave-5-finops-and-continual-improvement-playbook-16).
- The game-day learning loop is already DMAIC for one KPI (the score): [ADR-0041](../decisions/0041-chaos-game-days-score-and-improve-agents.md), [ADR-0044](../decisions/0044-skills-learn-through-gated-prs-with-slack-hitl.md).

## How it scales to a team / org
The same shape is a Lean Six Sigma programme: a champion per function, Green Belt analysts (here, an improvement crew), Black Belt review of the Analyze step, and a project register. Agents make the expensive parts cheap (data pulls, Pareto charts, first-draft root-cause trees), so more problems get a real project instead of a retro bullet. The control rule in Git is what auditors and ITIL's continual improvement register ask for.

## Pitfalls
- **Tiny samples.** Ten alerts a week give wide limits. Use XmR charts and longer windows, and lean on repeatable experiments; don't quote sigma levels from a homelab.
- **Goodhart.** A KPI that agents can move by gaming the measurement (closing alerts faster by ignoring them) needs a balancing KPI next to it.
- **Model-made numbers.** If an LLM computes the baseline, the project measures the model. Numbers come from code.
- **Too many projects.** One or two open at a time; the rest wait in the register.
