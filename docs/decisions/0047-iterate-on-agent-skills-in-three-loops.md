---
type: adr
title: Iterate on agent skills in three loops (offline bench, single-fault live trials, confirming game day), with per-alert runbooks
description: Fault-specific guidance moves from shared skills into per-alert runbooks; edits are tuned on an offline replay bench, confirmed by unattended single-fault live trials, and full game days only confirm a batch, without changing what agents may do.
domain: ai-stack
tags: [chaos-engineering, game-day, evals, hermes, skills, runbooks, grafana]
status: proposed
created: 2026-12-16
updated: 2026-12-16
visibility: public
reuse: portable
related: [0040-guarded-auto-remediation-with-circuit-breaker.md, 0041-chaos-game-days-score-and-improve-agents.md, 0043-breaker-opens-on-more-than-one-unhealthy-namespace.md, 0044-skills-learn-through-gated-prs-with-slack-hitl.md, ../../playbooks/11-game-day-2-skill-learning/PLAYBOOK.md]
supersedes: []
superseded_by: []
blog: candidate
---

# 0047. Iterate on agent skills in three loops, with per-alert runbooks

## Context
Game day 2 (gd2b) showed that the learning loop from ADR-0044 works but is too slow, too noisy and too expensive to tune with:

- **Slow.** One lesson costs a 1h40m cycle, about 3 hours in the eval gate (replays run one at a time) and several human steps (breaker reset, starting the cycle, pasting results).
- **Noisy.** Cycle 2 → 3 moved the total by 34 points with *no* skill change (377 → 411). One five-slot cycle can't tell a good lesson from luck.
- **Cross-talk.** Every lesson edits shared files (`alert-triage/SKILL.md`, `fault-signatures.yaml`), so a fix for one alert changes every alert. #108 added "don't speculate about outside tooling or an injected cause" to the multi-namespace signature. Cycle 4 then flagged `rca-cites-chaos` in three slots instead of one, and the breaker-drill slot stopped acting in both cycle 4 runs (411 → 350).
- **The gate let it through.** The gate did see the drop (B1 35.7 → 32.1), but at 3 samples it needs a tolerance of 6 points to stop failing harmless PRs, and 3.6 is inside that. It also replays one model call on recorded crew evidence, not Hermes's live tool-use flow.
- **Shared budget.** Gate replays and live cycles share the `chaos` key. Two gate runs plus a cycle spent its 30 USD on 2026-12-15, and cycle 4's judges all failed.

Shawn's ask: reach game-day goals faster, cheaper and with less human-in-the-loop, **without changing the agents' risk profile**. In his previous SRE work, Grafana alert runbooks gave on-call people direction for specific error types.

## Options considered
1. **Keep the game-day loop, just tune it** (more samples, parallel replays, own key). Helps cost and noise, but every lesson still needs a full cycle to confirm, and cross-talk stays.
2. **Repeat one fault live until a prompt is dialled in, then promote it to a skill** (Shawn's idea). Fast feedback on the real flow. On its own it's still ~15–20 minutes per sample, and noise needs several samples per edit.
3. **Three loops plus per-alert runbooks (chosen):** option 2 as the middle loop, a much cheaper offline bench in front of it, and runbooks so each lesson only touches its own alert.

## Decision
**Per-alert runbooks.**
- Fault-*specific* guidance moves into runbooks, one per alert rule: `hermes-skills/alert-triage/runbooks/<alertname>.md` in homelab-agents, delivered to Hermes by git-sync like the skills. The alert-triage skill tells Hermes to read the runbook for the firing alert, if there is one. Shared skills keep only general rules.
- Each chaos-lab alert rule gets a `runbook_url` annotation pointing at the runbook on GitHub, the Grafana convention, so humans see the same text.
- Runbooks describe **symptoms and checks**, never injected faults. The blinding check covers them. They are guidance only: the `remediate` skill and the signatures' `action` stay the only map to actions and stay security-boundary paths (ADR-0044). A runbook can't add an action.
- Retro lessons for one alert edit that alert's runbook. The gate then replays only that alert's episodes.

**Loop 1: offline bench (seconds to minutes, cents, no human).**
- `skill_eval` gets a bench mode: one branch, chosen faults, 8+ samples a side, replays in parallel, prints per-fault RCA score, `cites_chaos` rate and right-action rate, posts nothing.
- Claude (or the retro crew) iterates on a branch until the bench shows a clear gain. Runs on its own `eval` gateway key with its own budget, never `chaos`.
- The eval gate adopts the same settings for PRs: 6 samples, parallel, and an extra rule: **any rise in the `cites_chaos` rate or fall in the right-action rate fails the PR**, whatever the average.

**Loop 2: single-fault live trials (~20 minutes a run, no human).**
- The runner gets a trial mode: one fault, N repeats, records under `trials/` and kept out of game-day totals.
- B1 (the breaker drill) is refused in trial mode, so the breaker never opens and nobody needs to reset it.
- Trials run in `chaos-lab` only, with lab-remediate in its current mode and policy. A runbook change only applies when its alert fires, so trial runbooks can't affect other alerts.
- A runbook PR that wins on the bench merges as learnings-only (ADR-0044), then gets 3 live trials. If it loses to the previous runbook's trials, it's reverted.

**Loop 3: confirming game day.**
- Full cycles (all faults plus B1, one breaker reset) only confirm a batch of trial-proven changes, plus the held-out cycle at the end.
- Adding `runbook_url` changes the fingerprinted alert rules, so game day 2 continues as **gd2c** with a new baseline cycle.

**Unchanged:** lab-remediate actions, rate limits, breaker rules and human-only reset (ADR-0040, ADR-0043); the namespace allow-list; RBAC; security-boundary PRs still need Shawn (ADR-0044).

## Consequences
- A lesson goes from about 5 hours and several human steps to minutes on the bench and about an hour of unattended trials. A full cycle confirms a batch, not every lesson.
- Lessons can't leak into other alerts, so one bad lesson costs one alert's score, not the whole cycle.
- More samples cost more per check, but the bench runs on recorded evidence with a capped key, and fewer full cycles are needed. Net spend should fall; the scorecard will show it.
- New things to build: runbook files and the skill rule, `runbook_url` annotations, bench mode and the stricter gate, the `eval` key, runner trial mode, and a trials schedule.
- The bench is only as good as the recorded evidence. Live trials stay the check on what the bench can't see (timing, tool use, verification).
- gd2b's cycles 1–4 stay in the record as the "before" picture: the loop that was too slow, and the regression that showed why.
- Revisit if trial results and game-day results disagree (the trials are then missing something), or if runbooks start repeating each other (move the shared part back into the skill).

## In a team or enterprise setting
This is how teams already tune alerting and on-call: a runbook per alert, owned with the alert, changed in small steps and tried on a staging incident before it's trusted. Agents make the steps cheaper, so the same split applies: cheap offline evaluation for every change, a canary on real but isolated incidents, and a full exercise only to confirm a release. The permission boundary is kept apart from the knowledge, so better guidance never widens what an agent may do.
