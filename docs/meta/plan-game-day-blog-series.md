---
type: explanation
title: Plan - game day blog series in two stages
description: Why the chaos game day story is published as two posts (game days 1-2 now, game day 3 later), what each post must show, and what would change the plan.
domain: meta
tags: [blog, linkedin, chaos-engineering, game-day, continual-improvement]
status: proposed
created: 2026-12-18
updated: 2026-12-18
visibility: public
reuse: lab-specific
related: [../domains/ai-stack/report-chaos-game-day-1.md, ../domains/ai-stack/report-chaos-game-day-2.md, ../patterns/dmaic-for-agent-functions.md, ../decisions/0041-chaos-game-days-score-and-improve-agents.md, ../decisions/0047-iterate-on-agent-skills-in-three-loops.md, ../decisions/0048-score-remediation-not-mentions-of-chaos-tooling.md]
blog: none
---

# Plan: game day blog series in two stages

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

## What would change the plan
- Game day 3 lands within about two weeks: fold it into one post instead.
- A reviewer finds the stage 1 evidence too thin (for example, the corrected 457 relying on one rescored slot): lead with the measured 383 and the like-for-like 347 → 457 range, or wait for game day 3.

## Channels
Blog in this handbook (draft first, `draft: true`), then a short LinkedIn post linking to it, following the publishing notes in the project.
