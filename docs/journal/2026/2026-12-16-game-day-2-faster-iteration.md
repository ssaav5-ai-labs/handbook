---
type: journal
title: Game day 2 - cycle 4 regressed, so the learning loop splits into three
description: Cycle 4 lost budget, then regressed to 350 on rerun; the cause looked like cross-talk from one lesson, and Shawn and Claude chose a faster three-loop method with per-alert runbooks (ADR-0047).
domain: ai-stack
tags: [game-day, evals, hermes, runbooks]
status: active
created: 2026-12-16
updated: 2026-12-16
visibility: public
reuse: lab-specific
related: [../../decisions/0047-iterate-on-agent-skills-in-three-loops.md]
blog: candidate
---

# 2026-12-16 Game day 2: cycle 4 regressed, so the loop splits into three

- **Totals so far (gd2b, /500):** cycle 1 297, cycle 2 377, cycle 3 411 (same skills as cycle 2), cycle 4 rerun 350.
- **Cycle 4, first run, didn't count.** The `chaos` gateway key reached its 30 USD budget 14 minutes in, mostly spent by two eval-gate runs earlier that day. Every judge call failed, so root cause scored 0 everywhere. The `crews` key also ran out. Shawn raised `chaos` to 50, and `crews` and `hermes` to 10.
- **Cycle 4 rerun: 350, against 411.** `rca-cites-chaos` went from 1 slot to 3, and the breaker-drill slot took no action in both cycle 4 runs. The likely cause is #108, which added "don't speculate about outside tooling or an injected cause" to the multi-namespace rule. The gate saw a 3.6-point drop on B1, but its 6-point tolerance (needed at 3 samples) let it through.
- **Lesson:** one five-slot cycle varies by about 30 points on identical skills, every lesson edits files that every alert reads, and each lesson costs about 5 hours. That's too slow and too noisy to tune with.
- **Decision (Shawn):** iterate in three loops: an offline bench, unattended single-fault live trials, and full cycles only to confirm. Fault-specific guidance moves into per-alert runbooks, a Grafana `runbook_url` pattern Shawn used on earlier teams. Risk profile unchanged. [ADR-0047](../../decisions/0047-iterate-on-agent-skills-in-three-loops.md), playbook 11 step 8b. Game day 2 continues as gd2c.
