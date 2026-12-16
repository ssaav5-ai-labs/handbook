---
type: explanation
title: Operating model
description: How the lab runs as agent teams (Platform Engineering, SRE, Engineering Productivity, Security Operations, FinOps) that own standard functions, with Hermes as the service desk, crews as specialists, one maturity scale and DMAIC for continuous improvement.
domain: operating-model
tags: [operating-model, itil, sre, dora, finops, secops, six-sigma, hermes, crewai]
status: draft
created: 2026-12-15
updated: 2026-12-16
visibility: public
reuse: portable
related: [design-change-incident-problem.md, ../../decisions/0045-run-the-lab-as-agent-teams-by-function.md, reference-function-catalog.md, roadmap.md, ../../patterns/dmaic-for-agent-functions.md, ../ai-stack/index.md, ../../decisions/0038-claude-coordinates-changes-gitops-only-write-path.md]
blog: candidate
---

# Operating model

The lab is run like a small platform organisation whose staff are agents. Each **function** (incident management, change enablement, cost visibility…) is a standard practice borrowed from ITIL, SRE, DORA, NIST CSF or FinOps, owned by one **agent team**, built to one **function card**, scored on one **maturity scale** and improved with **DMAIC**. Decided in [ADR-0045](../../decisions/0045-run-the-lab-as-agent-teams-by-function.md) (accepted).

- [Function catalogue](reference-function-catalog.md): every function, its owner, level today, target and KPIs.
- [Roadmap](roadmap.md): the waves that take the catalogue from today's levels to the targets.
- [Change, incident and problem management](design-change-incident-problem.md): the three core ITSM processes, their lifecycles, records and agents.
- [Agent lifecycle management](reference-agent-lifecycle.md): how every agent, crew and tool is designed, tested, approved, deployed, operated, evaluated, improved and retired.
- [DMAIC for agent functions](../../patterns/dmaic-for-agent-functions.md): how a bad KPI becomes a measured improvement.

## Teams

| Team (Backstage `Group`) | Owns | Agents today |
|---|---|---|
| `sre` | Monitoring, incidents, problems, SLOs, capacity, continuity, chaos, and the observability kit (shared dashboards, per-service-type dashboards, rules and SLOs that every new service gets by default) | Hermes alert triage, `investigate_alert`, `weekly_capacity_report`, `lab-remediate`, `chaos-runner` |
| `platform-engineering` | Proxmox, k3s, Argo CD, ingress, configuration and inventory, versions, the IDP | none yet (playbooks and humans) |
| `engineering-productivity` | Change enablement, release and deployment, CI/CD, dev environments, engineering metrics, knowledge | 07b right-size PRs, gated skill PRs, the devbox delegation loop |
| `security-operations` | Vulnerabilities, secrets and identity hygiene, access review, supply chain, audit | none yet (Dependabot, gitleaks, push protection) |
| `finops` | Cost visibility, unit economics, optimisation, budgets | none yet (gateway budgets and alerts) |
| Continual improvement (me, process owner) | Scorecard, DMAIC projects, risk register | run reviews, game-day learning loop |

The service desk (Hermes) is shared by every team. The AI Factory and its products join as owners of their own services later; they consume these functions, they don't duplicate them.

## Who does what: Hermes, crews, deterministic jobs

```mermaid
flowchart LR
  subgraph In[Inputs]
    A[Grafana alerts]
    R[Slack requests]
    S[Schedules]
    P[Pull requests]
  end
  subgraph Desk[Service desk]
    H[Hermes]
  end
  subgraph Teams[Crews MCP server: tools grouped by team]
    SRE[sre tools]
    PE[platform tools]
    EP[eng-productivity tools]
    SEC[secops tools]
    FIN[finops tools]
    CI[improvement tools]
  end
  J[Deterministic jobs: ops_metrics, cost, scans]
  subgraph Write[Write paths]
    PR[PR -> CI -> Argo CD]
    LA[lab-actions: approved]
    LR[lab-remediate: guarded]
  end
  A & R & S --> H --> Teams
  P --> EP
  J --> Teams
  Teams --> H
  Teams --> PR
  H --> LA & LR
```

- **Hermes is the service desk.** It is the one front door for events, requests and approvals, and posts every report. It doesn't own any function's logic.
- **Crews are the specialists.** Each team's work is a set of tools on the crews MCP server ([ADR-0027](../../decisions/0027-crewai-crews-as-mcp-tools.md)). One image and one pod hold every team's tools until a team needs its own credentials or memory budget.
- **Code calculates the facts, the model interprets them, the agent recommends, policy decides what is permitted, and I keep authority over consequential decisions.** KPIs, costs and scan results come from deterministic jobs and a metrics catalogue; an LLM only writes the verdict and the narrative, as the capacity report already does.
- **Every agent is a managed service** with an owner, card, permissions, KPIs, cost, evals and a retirement path ([agent lifecycle](reference-agent-lifecycle.md)).
- **Three consumers:** human developers, platform engineers and agents. Each capability names the interface each one uses (Git, MCP tool, Slack, later Backstage).
- **Writes keep their existing paths.** PRs ([ADR-0038](../../decisions/0038-claude-coordinates-changes-gitops-only-write-path.md)), `lab-actions` with approval ([ADR-0029](../../decisions/0029-agent-writes-only-through-an-approval-gated-mcp-server.md)), or `lab-remediate` behind the breaker ([ADR-0040](../../decisions/0040-guarded-auto-remediation-with-circuit-breaker.md)). A new function never gets a new write path without its own ADR.

## Function card

Every function is designed on this card before any code is written. The card is the function's section in the catalogue, plus a skill or crew tool README that repeats it.

| Field | What it says |
|---|---|
| ID and owner | `SRE-03`, team `sre` |
| Sources | ITIL practice, SRE, DORA, CSF or FinOps term it implements |
| Trigger | Alert, schedule, Slack request or PR event |
| Inputs | Read-only MCP sources it uses (k8s, Grafana, GitHub, gateway spend, Langfuse) |
| Agent | Hermes skill, crew tool or deterministic job, and its model alias |
| Outputs | Slack post, PR, record in Git |
| Write path and autonomy | PR / `lab-actions` / `lab-remediate`; ADR-0038 level L1-L4 and the layer's ceiling |
| KPIs | Each with an operational definition: unit, what counts as a defect, data source, frequency |
| Control | Target, threshold or control-chart rule; the alert or scorecard line that watches it |
| Runbook and evals | The runbook link and how the function is tested (drill, game day, replay) |

## Maturity scale

One scale for every function, so a CNCF, ITIL or FinOps reader can each find their own model in it.

| Level | Name | Means | Autonomy (ADR-0038) | Roughly equals |
|---|---|---|---|---|
| 0 | Absent | Nobody does it | — | — |
| 1 | Manual | I do it when I remember, maybe with notes | — | CNCF Provisional, FinOps Crawl |
| 2 | Documented | A runbook or playbook makes it repeatable; agents may read and draft | L1 | CNCF Operationalized |
| 3 | Agent-assisted and measured | An agent detects or analyses and proposes; I approve each action; KPIs have a baseline | L1-L2 | CNCF Scalable, FinOps Walk |
| 4 | Agent-operated within guardrails | The agent acts inside an allow-list, budget and breaker, and reports; I review afterwards | L3-L4 | FinOps Run |
| 5 | Self-improving | KPIs are under statistical control and DMAIC projects, game days and gated learning PRs keep moving them | L3-L4 plus ADR-0044 | CNCF Optimizing |

Rules:
- A function can't rise above its layer's autonomy ceiling in ADR-0038, and nothing on that ADR's "always human" list moves.
- A level counts only with evidence: a run, a PR, a chart or a game-day score, linked from the catalogue.
- Levels are reassessed every quarter in the maturity review (CI-01). Going down is allowed and recorded. How the weekly, monthly and quarterly reviews run and how the next step is chosen: [operating reviews](runbook-operating-reviews.md).

## Agent design patterns in use

These are the reusable shapes. New functions should pick one before inventing another.

| Pattern | Shape | Where it runs today |
|---|---|---|
| Triage → investigate → scribe | Cheap model plans checks, tools gather facts, cheap model writes | `investigate_alert` |
| Deterministic core, LLM verdict | Code computes the numbers, the model writes one line | `weekly_capacity_report` |
| Agent proposes, gate merges | Agent opens a PR; CI and an allow-list or a human merge | 07b right-size, gated skill PRs |
| Guarded action | Reversible action, rate limits, fail-closed breaker, shadow mode first | `lab-remediate` |
| Approval card | Each risky write is one "Allow once" in Slack | `lab-actions`, `#homelab-approvals` |
| [Agent finds, human acts](../../patterns/agent-finds-human-acts.md) | Agent drafts, a person sends | Job search |
| Scored experiment | Hidden ground truth, a judge, repeated cycles | Chaos game days |
| [DMAIC loop](../../patterns/dmaic-for-agent-functions.md) | KPI signal → project → PRs → control rule | Planned (roadmap wave 5) |

## How the frameworks map

| Framework | What it gives the lab | Where it shows |
|---|---|---|
| ITIL Version 5 | The function names and boundaries (34 practices; the lab uses about 25) | Catalogue "Sources" column |
| DevOps / DORA | Delivery metrics: lead time, deployment frequency, failed deployment recovery time, change failure rate, rework rate | EP-02, EP-05 |
| SRE | SLOs, error budgets, toil budget, blameless reviews | SRE-02..04, CI-02 |
| CNCF platform maturity | Platform-as-product view: investment, adoption, interfaces, operations, measurement | PE functions, maturity scale |
| NIST CSF 2.0 | Security functions: Govern, Identify, Protect, Detect, Respond, Recover | SEC functions |
| FinOps Framework | Inform, Optimize, Operate; Crawl, Walk, Run; AI token spend as its own category | FIN functions |
| Lean Six Sigma | DMAIC, operational definitions, control charts, Pareto and root-cause tools, waste (toil) | CI-02, the DMAIC pattern |
