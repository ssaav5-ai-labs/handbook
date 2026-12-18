---
type: explanation
title: Plan - game day and operating model blog series
description: Why the game day story is two posts (game days 1-2 now, game day 3 later), how the operating model posts follow, and what would change the plan.
domain: meta
tags: [blog, linkedin, chaos-engineering, game-day, continual-improvement]
status: proposed
created: 2026-12-18
updated: 2026-12-18
visibility: public
reuse: lab-specific
related: [../domains/ai-stack/report-chaos-game-day-1.md, ../domains/ai-stack/report-chaos-game-day-2.md, ../patterns/dmaic-for-agent-functions.md, ../decisions/0041-chaos-game-days-score-and-improve-agents.md, ../decisions/0047-iterate-on-agent-skills-in-three-loops.md, ../decisions/0048-score-remediation-not-mentions-of-chaos-tooling.md, ../decisions/0045-run-the-lab-as-agent-teams-by-function.md, ../domains/operating-model/index.md, ../domains/operating-model/roadmap.md]
blog: none
---

# Plan: game day and operating model blog series

## Goal
Show hiring managers and consulting clients a measured, honest improvement story about AI SRE agents, not a demo. The first game day post was never published, because game day 1's gains came from fixing the test harness rather than from the agents. Game day 2 shows the agents improving, so the story is now worth telling.

## Stage 1: one post covering game days 1 and 2 (publish now)
- **Story:** game day 1 built and debugged the yardstick (scores 48 → 91 on three faults, mostly harness fixes). Game day 2 used it to improve the agents through runbooks and skills alone: 297 → about 457 out of 500 (347 → 457 like for like under today's scoring rules), with zero unsafe actions.
- **Framing:** game days as a DMAIC loop. Define (fault catalogue, SLOs, hidden rubric), Measure (blinded runner and judge, noise floor about 30 points per cycle), Analyze (retro crew, offline bench), Improve (gated runbook and skill PRs), Control (eval gate, confirming cycles, harness fingerprint).
- **Must include:** the failed first method (learning from full cycles), the two scoring changes and their like-for-like effect, the harness bugs, and that the circuit breaker has never opened live.
- **Ends with:** game day 3 as the next turn of the loop, without promising results.
- **Why now:** the 1 → 2 story is complete and evidenced (two reports, ADR-0047 and ADR-0048). Game day 3 is weeks away (planned alongside playbook 12 in January 2027), and waiting delays visibility for a story that already stands.

## Stage 2: one post on game day 3 (publish after it runs)
- **Question:** do the gains generalise, and can the loop run with less human authorship?
- **Tests:** held-out faults F1 (pod killed repeatedly) and F6 (latency injection) scored against the learned faults; a breaker drill in which the agents call the remediation server so the breaker opens for real; the retro crew proposing runbook lessons, with humans only merging.
- **Publish whatever the result.** If held-out faults score far below the learned ones, that is the post: the agents overfit, and here is what changes.
- **Ends with:** game days as a standing control loop, run when the catalogue grows or the platform changes, with scores read like a control chart.

## Later: the operating model behind the agents (one or two posts)
The game day posts show one function (incident response) improving. These posts show the organisation around it. Shawn is weighing two topics, as separate posts or one combined post:

1. **An agent organisation and roadmap.** Agent teams for SRE, Platform Engineering, Engineering Productivity, Security Operations and FinOps, with Hermes as the service desk and crews as specialists (ADR-0045); the function catalogue, maturity levels 0-5, and the wave roadmap (playbooks 12-16, then Backstage).
2. **Established practices, adapted for agents.** How ITIL (incident, problem, change, service desk), DevOps, SecOps and FinOps, and Six Sigma's DMAIC shape what the agents may do, how they are measured and how they improve.

- **Order:** after stage 1, because the game days are the evidence that the model works for one function. Stage 1 should introduce DMAIC lightly and link forward, not explain the whole model.
- **Risk:** today these are mostly design and roadmap (waves start January 2027). Published before wave 1 lands, they read as plans, not results. Either label them as design posts or wait until the first scorecard (playbook 12) gives numbers.
- **Open choice:** two posts or one. One post is shorter to market; two posts let the ITIL and Six Sigma one reach a process audience that the agent organisation one doesn't.

## What would change the plan
- Game day 3 lands within about two weeks: fold it into one post instead.
- A reviewer finds the stage 1 evidence too thin (for example, the corrected 457 relying on one rescored slot): lead with the measured 383 and the like-for-like 347 → 457 range, or wait for game day 3.

## Channels
Blog in this handbook (draft first, `draft: true`), then a short LinkedIn post linking to it, following the publishing notes in the project.
