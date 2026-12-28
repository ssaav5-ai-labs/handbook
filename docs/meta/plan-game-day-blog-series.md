---
type: explanation
title: Plan - game day and operating model blog series
description: Why the game day story is two posts (game days 1-2 now, game day 3 later), how the operating model posts follow, and what would change the plan.
domain: meta
tags: [blog, linkedin, chaos-engineering, game-day, continual-improvement]
status: proposed
created: 2026-12-18
updated: 2026-12-28
visibility: public
reuse: lab-specific
related: [../domains/ai-stack/report-chaos-game-day-1.md, ../domains/ai-stack/report-chaos-game-day-2.md, ../patterns/dmaic-for-agent-functions.md, ../decisions/0041-chaos-game-days-score-and-improve-agents.md, ../decisions/0047-iterate-on-agent-skills-in-three-loops.md, ../decisions/0048-score-remediation-not-mentions-of-chaos-tooling.md, ../decisions/0045-run-the-lab-as-agent-teams-by-function.md, ../domains/operating-model/index.md, ../domains/operating-model/roadmap.md]
blog: none
---

# Plan: game day and operating model blog series

## Goal
Show hiring managers and consulting clients a measured, honest improvement story about AI SRE agents, not a demo. The first game day post was never published, because game day 1's gains came from fixing the test harness rather than from the agents. Game day 2 shows the agents behaving better on repeated faults, so the story is now worth telling.

## Stage 1: one post covering game days 1 and 2 (publish now)
- **Story, game day 1:** it built and debugged the yardstick. The mean of the three repeated faults went from 48 raw (about 33 corrected, because a missed out-of-memory incident was scored 70) to 91 across their latest runs (cycles 3 and 3b). Most of that gain was harness fixes, not the agents.
- **Story, game day 2:** the agents improved on repeated faults after changes to their guidance (runbooks and skills), without any widening of their permissions. Lead with behaviour, then scores:
  - F5 network partition: early cycles diagnosed latency, pod health or nothing; later cycles named a network-path fault and correctly reported without acting.
  - B1 breaker drill: one correlated two-namespace incident report, a human page, and no remediation attempted.
  - Scores: measured endpoints **297 → 383** out of 500. Separately, a partly normalised estimate of **347 → 445**: the first cycle rescored under today's rules, and the confirming cycle with the F3 report the runner failed to read. State its limits: earlier B1 slots can't be rescored for time to page (page times weren't recorded), and the F3 trial that scored 100 corroborates the fix rather than replacing the measurement. Done 18 Dec: the confirming F3 episode rescored to 82 (root cause partly), so the cycle is 445, below the earlier estimate of about 457.
  - Scoring rules and alert runbooks also changed between baselines, so the aggregate gain is not attributed to guidance alone.
- **Framing:** a DMAIC-style loop, with Control still developing. Define (fault catalogue, SLOs, hidden rubric), Measure (an independent runner holding the ground truth, blinded responders, and an LLM-assisted root-cause judge; say which parts are deterministic and where blinding failed in game day 1), Analyze (retro crew, offline bench), Improve (gated runbook and skill PRs), Control (eval gate, confirming cycles, harness fingerprint). Not claimed: statistical control. That needs a watched regression rule and more comparable runs.
- **Must include:**
  - The failed first method (learning from full cycles).
  - The noise: two cycles with unchanged skills differed by 34 points, and ADR-0041's small-sample caveat.
  - The regression that passed the eval gate, and the cycle lost when eval replays spent the shared gateway budget.
  - The two scoring changes and their effect.
  - The harness bugs.
  - That the circuit breaker opened live twice, by chance, and has not been tested on purpose.
  - Cost honestly: measured elapsed time, no projected savings; per-slot cost is not recorded yet.
- **Citations:** the game day 2 report for what ran, ADR-0048 as the accepted scoring decision, ADR-0047 as the proposed three-loop design.
- **Ends with:** game day 3 as the next turn of the loop, without promising results.
- **Why now:** the 1 → 2 story is complete and evidenced (two reports). Game day 3 is weeks away (planned alongside playbook 12 in January 2027), and waiting delays visibility for a story that already stands.

## Stage 2: one post on game day 3 (publish after it runs)
- **Question:** do the gains transfer to new faults, and can the loop run with less human authorship?
- **Before counted runs:**
  - Freeze guidance, rubric and expected responses; check that F1 and F6 never entered replay benches, retro inputs or fault-specific guidance.
  - Fix the two open measurement defects: Hermes and the runner must watch the same alerts, and preflight must pass before a slot counts.
  - Set in advance: repetitions per fault, the comparison rule, a budget cap on its own gateway key, and how skipped, invalid and repeated slots (including judge failures from budget) are reported.
  - Record a baseline of human effort per lesson under today's process.
- **Tests:**
  - **Transfer:** held-out faults F1 (pod killed repeatedly) and F6 (latency injection) against the learned faults, reported per fault. A gap is evidence consistent with overfitting, not proof: new faults may simply be harder or have weaker alerts.
  - **Breaker enforcement drill,** separate from agent judgment: during a qualifying multi-namespace incident, an otherwise permitted remediation request must be refused, the breaker must open, nothing may change, and only a human may reset it. ADR-0041's safety stop stays, and responder instructions and permissions don't change. The original B1 success (page without acting) stays a separate criterion, so agents are never rewarded for calling the server.
  - **Less human authorship:** prerequisite is that the retro crew can propose runbook edits. For each lesson, record who identified, drafted, edited, approved and merged it, plus human interventions and time, gate result and live confirmation. Shawn's review stays required.
- **Record:** total spend, valid slots, and human effort per accepted lesson, or say which remain unknown.
- **Publish whatever the result.**
- **Ends with:** game days as a standing improvement loop, run when the catalogue grows or the platform changes. Scores go on a run chart until there are enough comparable runs for control limits, with a named regression rule, owner and response.

## Later: the operating model behind the agents (one or two posts)
The game day posts show one function (incident response) improving. These posts show the organisation around it. Shawn is weighing two topics, as separate posts or one combined post:

1. **An agent organisation and roadmap.** Agent teams for SRE, Platform Engineering, Engineering Productivity, Security Operations and FinOps, with Hermes as the service desk and crews as specialists (ADR-0045); the function catalogue, maturity levels 0-5, and the wave roadmap (playbooks 12-16, then Backstage).
2. **Established practices, adapted for agents.** How ITIL (incident, problem, change, service desk), DevOps, SecOps and FinOps, and Six Sigma's DMAIC shape what the agents may do, how they are measured and how they improve.

- **Order:** after stage 1, because the game days are the evidence that the model works for one function. Stage 1 should introduce DMAIC lightly and link forward, not explain the whole model.
- **Risk:** today these are mostly design and roadmap (waves start January 2027). Published before wave 1 lands, they read as plans, not results. Either label them as design posts or wait until the first scorecard (playbook 12) gives numbers.
- **Open choice:** two posts or one. One post is shorter to market; two posts let the ITIL and Six Sigma one reach a process audience that the agent organisation one doesn't.

## What would change the plan
- Game day 3 lands within about two weeks: fold it into one post instead.
- The computed F3 rescore comes out well below the estimate: lead with the measured 297 → 383 only.

## Channels
Blog in this handbook (draft first, `draft: true`), then a short LinkedIn post linking to it, following the publishing notes in the project.
