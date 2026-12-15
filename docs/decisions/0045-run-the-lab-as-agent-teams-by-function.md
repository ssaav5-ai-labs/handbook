---
type: adr
title: Run the lab as agent teams that own standard functions, scored on one maturity scale and improved with DMAIC
description: The lab's operations are a catalogue of standard functions (from ITIL, SRE, DORA, NIST CSF and FinOps), each owned by an agent team and built as a Hermes skill or crew tool on one shared function card; maturity is scored 0-5 and continuous improvement follows Six Sigma's DMAIC on measured KPIs.
domain: operating-model
tags: [operating-model, itil, sre, dora, finops, secops, six-sigma, dmaic, hermes, crewai, agents]
status: accepted
created: 2026-12-15
updated: 2026-12-15
visibility: public
reuse: portable
related: [../domains/operating-model/index.md, ../domains/operating-model/design-change-incident-problem.md, ../domains/operating-model/reference-function-catalog.md, ../domains/operating-model/roadmap.md, ../patterns/dmaic-for-agent-functions.md, 0027-crewai-crews-as-mcp-tools.md, 0029-agent-writes-only-through-an-approval-gated-mcp-server.md, 0035-catalog-metadata-from-one-taxonomy-in-git.md, 0038-claude-coordinates-changes-gitops-only-write-path.md, 0040-guarded-auto-remediation-with-circuit-breaker.md, 0041-chaos-game-days-score-and-improve-agents.md, 0044-skills-learn-through-gated-prs-with-slack-hitl.md]
supersedes: []
superseded_by: []
blog: candidate
---

# 0045. Run the lab as agent teams that own standard functions, scored on one maturity scale and improved with DMAIC

## Context
The lab has grown one useful agent at a time: Hermes triages alerts, the CrewAI crews investigate and report capacity, `lab-remediate` fixes a few things behind a breaker, 07b opens right-size PRs, game days score the agents, and skills learn through gated PRs. Each piece was a good decision, but nothing says which operational work the lab should cover, who (which agent team) owns it, how good each piece is, or what to build next. There is no way to tell a hiring manager "this is the operating model" or to compare the lab with how a real Platform Engineering, SRE and Engineering Productivity organisation works.

Industry already has the vocabulary:
- **ITSM:** ITIL Version 5 (January 2026) keeps 34 practices in two groups (product and service management, general management) and adds AI and product guidance.
- **DevOps:** DORA's five delivery metrics (lead time, deployment frequency, failed deployment recovery time, change failure rate, rework rate).
- **SRE:** SLOs and error budgets, toil budgets, blameless post-incident reviews.
- **Platform Engineering:** CNCF's platform maturity model (Investment, Adoption, Interfaces, Operations, Measurement; Provisional to Optimizing).
- **SecOps:** NIST CSF 2.0 functions (Govern, Identify, Protect, Detect, Respond, Recover).
- **FinOps:** the FinOps Framework (Inform, Optimize, Operate; Crawl, Walk, Run), which now has an AI technology category for token spend.
- **Continuous improvement:** Lean and Six Sigma (DMAIC, control charts, Pareto, root-cause tools).

Constraints: three small nodes (two with 8 GB), a model budget of a few dollars a month per agent key, one human (me) who must not become the bottleneck (ADR-0038), and every action still going through the existing write paths (ADR-0029, ADR-0038, ADR-0040, ADR-0044).

## Options considered
1. **Keep growing agent by agent.** Cheapest now, but the work stays reactive, there is no coverage map and nothing to measure progress against.
2. **Adopt one framework whole (ITIL only, or the CNCF model only).** Recognisable, but ITIL alone says nothing about SLOs, DORA or token costs, and the CNCF model only covers the platform team.
3. **A function catalogue that borrows from all of them, owned by agent teams, on one maturity scale, improved with DMAIC.** One page maps each function to its source practices, so it reads correctly to an ITSM, an SRE or a FinOps reader. More upfront writing.
4. **Buy or self-host an ITSM tool (for example a ServiceNow developer instance or GLPI) as the system of record.** Realistic for an enterprise, but it duplicates Git and Slack, costs RAM and makes agents learn another API.

## Decision
Option 3.

- **Teams.** Five agent teams, written as Backstage `Group`s when the catalogue (ADR-0035) is built: `platform-engineering`, `sre`, `engineering-productivity`, `security-operations` and `finops`. A sixth function, **continual improvement**, is led by me as process owner (Six Sigma champion and Black Belt role) with an improvement crew as analyst. Every function has exactly one owning team.
- **Function catalogue.** The functions, their source practices, today's maturity, target maturity and the agent that runs them are listed in the [function catalogue](../domains/operating-model/reference-function-catalog.md). Adding or retiring a function is a PR to that page; changing an owner, autonomy ceiling or write path needs an ADR.
- **Function card.** Every function is built to the same card: owner, trigger, inputs (read-only MCP), agent (Hermes skill, crew tool or deterministic job), outputs, write path, autonomy level (ADR-0038 L1-L4), KPIs with an operational definition, control (threshold or control chart) and runbook.
- **How Hermes and CrewAI split the work.** Hermes is the **service desk**: the single front door for events (alerts), requests (Slack asks) and approvals, and the place reports are posted. Crews are the **specialist teams**: each team's work is a set of tools on the crews MCP server (ADR-0027), grouped by team. All crew tools stay in one image and one pod until a team's tools need different credentials or more memory than the pod allows. Writes still go only through PRs (ADR-0038), `lab-actions` (ADR-0029) or `lab-remediate` (ADR-0040).
- **Maturity scale 0-5.** 0 absent, 1 manual, 2 documented and repeatable, 3 agent-assisted and measured, 4 agent-operated within guardrails, 5 self-improving under statistical control. A function's level can't exceed its layer's autonomy ceiling in ADR-0038, and the "always human" list there is unchanged. Levels are reassessed every quarter with evidence (links to runs, PRs, charts).
- **Continuous improvement with DMAIC.** Each function's KPIs are measured weekly by deterministic code, not by an LLM. A KPI that breaks a control rule or misses its target opens an improvement project that goes through Define, Measure, Analyze, Improve and Control. Improvements land as PRs under ADR-0044's gates, and Control means the KPI's rule is in Git and watched. See the [DMAIC pattern](../patterns/dmaic-for-agent-functions.md).
- **Change, incident and problem management** run as one loop (incident → problem → change → back to incident when a change fails), designed in [change, incident and problem management](../domains/operating-model/design-change-incident-problem.md).
- **Roadmap.** Built in waves, each with a measurable exit gate: [roadmap](../domains/operating-model/roadmap.md). Measurement comes first, because no later wave can show improvement without a baseline.

## Consequences
- The lab has a coverage map and a scorecard that a hiring manager, an ITSM person or an SRE can each read in their own terms.
- New agent work starts from a function card, so it arrives with KPIs, an owner and a write path instead of adding them later.
- More writing per function, and the weekly measurement job becomes a dependency for every wave after the first.
- Homelab volumes are small: a week may hold ten alerts and twenty PRs. Control charts on such small samples flag little; the game days (ADR-0041) supply controlled, repeated experiments where sample size matters, and individuals (XmR) charts are used instead of sigma levels for weekly data.
- No ITSM tool: tickets are Slack threads plus Git (PRs, issues, journal). Revisit if a second human joins or if the request volume outgrows threads.
- Revisit the team split when Backstage (ADR-0034) exists, and when the AI Factory starts owning products.

## In a team or enterprise setting
This is how a platform organisation is usually drawn up: teams own capabilities, capabilities map to ITIL practices for audit and ITSM tooling, DORA and SLOs measure the engineering side, FinOps measures the money and NIST CSF the risk. The difference here is that each team's staff are agents with an explicit autonomy level. In a company the same function cards become the contract between a human team and its agents: the card says what the agent may do alone, what needs a named approver, and which KPI proves it is working. Tickets would live in the ITSM tool of record (ServiceNow, Jira Service Management) with the agents as its API clients, and improvement projects would go through the company's Lean or Six Sigma programme with the control charts as evidence.
