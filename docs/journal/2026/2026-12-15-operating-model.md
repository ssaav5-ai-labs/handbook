---
type: journal
title: Operating model - agent teams, function catalogue and roadmap
description: Defined the lab's standard operational functions, owning agent teams, a 0-5 maturity scale, DMAIC-based improvement and a six-wave roadmap (ADR-0045 proposed).
domain: operating-model
tags: [operating-model, itil, sre, dora, finops, secops, six-sigma]
status: active
created: 2026-12-15
updated: 2026-12-15
visibility: public
reuse: lab-specific
blog: candidate
---

# 2026-12-15: Operating model - agent teams, function catalogue and roadmap

## Goal
Define the standard functions the lab should run and a roadmap for Hermes and the CrewAI crews to cover Platform Engineering, SRE and Engineering Productivity, drawing on DevOps, SecOps, FinOps, ITSM/ITIL and Six Sigma continuous improvement.

## What I did
- Checked the current frameworks: ITIL Version 5 (January 2026, 34 practices in two groups), DORA's five metrics (rework rate added in 2025), the CNCF platform maturity model, the FinOps Framework (AI as a technology category) and NIST CSF 2.0.
- Wrote the [operating model](../../domains/operating-model/index.md), the [function catalogue](../../domains/operating-model/reference-function-catalog.md) (33 functions at first, 34 with AGT-01; assessed today; SRE-08 observability kit added after Shawn pointed out SRE owns shared and reusable dashboards and rulesets), the [roadmap](../../domains/operating-model/roadmap.md) and the [DMAIC pattern](../../patterns/dmaic-for-agent-functions.md).
- Baseline: strongest today are resilience testing (4), incidents, capacity, change enablement and knowledge (3); weakest are engineering metrics, the IDP and security monitoring (0).

## What broke and how I fixed it
Nothing; design only.

## Decisions made (link ADRs)
- [ADR-0045](../../decisions/0045-run-the-lab-as-agent-teams-by-function.md) proposed: five agent teams, Hermes as service desk, crews as specialists, one function card, a 0-5 maturity scale tied to ADR-0038's autonomy levels, DMAIC for improvement.
- Later the same day: Shawn reviewed and merged it (handbook #119) and accepted ADR-0045.

## Next
Accept or amend ADR-0045, then write playbook 12 (wave 1: owners, KPIs and the weekly scorecard).
- Evening: an external review (ChatGPT) of the roadmap. Applied: strategic outcomes and design principles; build vs observation windows with overlapping waves; baseline security in wave 1, operational security in wave 2 and guardrails required before any new agent-merged change class in wave 3; cost and agent-effectiveness metrics (intervention per successful task, approval latency, cost per successful task) from wave 1; a metrics catalogue and canonical incident records; user-facing SLIs before SLOs; platform consumers defined in wave 1; a new [agent lifecycle](../../domains/operating-model/reference-agent-lifecycle.md) function (AGT-01); risks, assumptions and a failed-gate procedure. ADR-0045 unchanged (accepted); the roadmap and catalogue are living pages.
- Shawn noticed the loop (idea → Claude proposes → align → Claude builds → ChatGPT reviews → Claude applies with pushback) and asked to automate the review step through OpenRouter: [ADR-0046](../../decisions/0046-cross-model-review-of-design-changes.md) (proposed), playbook 17, gateway alias `review` (homelab-gitops PR, Shawn merges), devbox script `scripts/review/review-pr`, function EP-07.
