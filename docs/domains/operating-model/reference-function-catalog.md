---
type: reference
title: Function catalogue
description: Every standard operational function the lab covers, its source practices (ITIL, SRE, DORA, NIST CSF, FinOps, Six Sigma), owning agent team, maturity today and target, the agent that runs it and its KPIs.
domain: operating-model
tags: [operating-model, itil, sre, dora, finops, secops, maturity, kpi]
status: active
created: 2026-12-15
updated: 2026-12-16
visibility: public
reuse: portable
related: [index.md, roadmap.md, ../../decisions/0045-run-the-lab-as-agent-teams-by-function.md, ../ai-stack/reference-sre-crews.md, ../ai-stack/reference-hermes.md]
blog: candidate
---

# Function catalogue

One row per function. **Level** is the [maturity scale](index.md#maturity-scale) (0-5), assessed 2026-12-15 from what is built and running; **Target** is the level the [roadmap](roadmap.md) aims for by mid-2027. **Agent** says what runs the function: ✅ exists, 🔨 to build. Write paths are always a PR (ADR-0038), `lab-actions` (ADR-0029) or `lab-remediate` (ADR-0040).

Sources: ITIL Version 5 practice names; SRE = Google SRE practices; DORA = the five delivery metrics; CSF = NIST CSF 2.0 function; FinOps = FinOps Framework phase; CNCF = CNCF platform maturity aspect.

## Service desk (Hermes, shared by all teams)

| ID | Function | Sources | Level | Target | Agent | KPIs |
|---|---|---|---|---|---|---|
| SD-01 | Service desk: one front door for events, requests and approvals | ITIL Service Desk | 3 | 4 | ✅ Hermes in Slack (DMs, `#homelab-alerts`, `#homelab-approvals`) | Time to first response; requests answered without me |
| SD-02 | Service request fulfilment (restart, new namespace, key rotation, "open a PR for…") | ITIL Service Request Management | 2 | 3 | ✅ Hermes + `lab-actions` for runtime asks; 🔨 PR-only GitHub App for change asks (ADR-0038 phase 3) | Requests fulfilled per week; fulfilment time; % needing a human |

## SRE

| ID | Function | Sources | Level | Target | Agent | KPIs |
|---|---|---|---|---|---|---|
| SRE-01 | Monitoring and event management | ITIL Monitoring and Event Management; SRE golden signals; CSF Detect | 3 | 4 | ✅ Grafana Cloud rules in Git (ADR-0026), Hermes poller (ADR-0024); 🔨 alert-quality review in the weekly scorecard | Alerts per week; actionable ratio (alerts that led to an action ÷ all); duplicate/flapping count |
| SRE-02 | [Incident management](design-change-incident-problem.md#incident-management-sre-02) | ITIL Incident Management; SRE incident response; CSF Respond | 3 (4 in `chaos-lab`) | 4 | ✅ Hermes triage → `investigate_alert` crew → `lab-remediate` behind the breaker | MTTA, MTTR, % auto-resolved, breaker trips |
| SRE-03 | [Problem management and post-incident review](design-change-incident-problem.md#problem-management-sre-03) | ITIL Problem Management; SRE blameless postmortems | 2 | 4 | ✅ game-day RCAs and judge panel (ADR-0041); 🔨 `problem_review` crew tool: groups incidents by signature, Pareto of causes, opens problem records and fix PRs | Repeat incidents per signature; problems closed per month; RCA score |
| SRE-04 | Service level management (SLOs, error budgets) | ITIL Service Level Management; SRE SLOs | 1 | 3 | ✅ one SLO (`chaos-lab`); 🔨 user-facing SLIs and dependencies first, then SLOs for the gateway, Hermes and Argo CD with burn-rate alerts in Git | SLO attainment; budget burned per window |
| SRE-05 | Capacity and performance management | ITIL Capacity and Performance Management | 3 | 4 | ✅ `weekly_capacity_report`, 07b right-size PRs (ADR-0037) | Requested vs peak memory per node; right-size PRs merged; OOM kills |
| SRE-06 | Availability and continuity (backups, restores, DR) | ITIL Availability Management, Service Continuity Management; CSF Recover | 2 | 3 | ✅ Proxmox cross-node backups, etcd snapshots, restore runbooks; 🔨 monthly restore drill reported by a crew tool | Last successful backup age; last tested restore age; restore time |
| SRE-07 | Resilience testing (chaos game days) | ITIL Service Validation and Testing; SRE chaos engineering | 4 | 5 | ✅ Chaos Mesh, `chaos-runner` judge, three-cycle game days (ADR-0041, ADR-0044) | Game-day score per cycle; safety-gate breaches (target 0) |
| SRE-08 | Observability as a product: dashboards as code for infrastructure and shared services, and a reusable kit per service type (dashboard, recording and alert rules, SLO) stamped from catalogue labels | ITIL Monitoring and Event Management, Service Level Management; SRE; CNCF Interfaces | 1 | 4 | ✅ alert rules in Git (20); ◐ one gateway dashboard, edited in the UI; the [observability inventory](../platform/reference-observability-inventory.md) lists every service's coverage and gaps; 🔨 dashboards synced from Git by CI, `obs-kit` templates per service type (HTTP service, worker/CronJob, LLM agent), included by default in every golden-path template and AI Factory product | % services with dashboard + alerts + SLO from the kit (target 100%); dashboards edited only in the UI (target 0) |

## Platform Engineering

| ID | Function | Sources | Level | Target | Agent | KPIs |
|---|---|---|---|---|---|---|
| PE-01 | Infrastructure and platform management (Proxmox, k3s, Argo CD, ingress) | ITIL Infrastructure and Platform Management; CNCF Operations | 2 | 3 | ✅ playbooks, OpenTofu, Argo CD; 🔨 `platform_health` tool: node, etcd, Argo app health in the weekly scorecard | Argo apps out of sync or degraded; node NotReady minutes |
| PE-02 | Configuration management and asset inventory | ITIL Service Configuration Management, IT Asset Management; CSF Identify | 1 | 3 | ✅ Git is the configuration record; 🔨 `homelab-catalog` taxonomy (ADR-0035) and a drift check (labels, owners, untracked resources) | % resources with an owner label; drift findings |
| PE-03 | Software lifecycle: versions, upgrades, end of life (k3s, Proxmox, charts, images) | ITIL Infrastructure and Platform Management; CSF Protect | 1 | 3 | ✅ `check-versions.sh`; 🔨 version watcher (Renovate or a crew tool, see open questions) opening pinned-digest bump PRs | Components behind latest minor; days behind; EOL components |
| PE-04 | Service catalogue and golden paths (IDP) | ITIL Service Catalog Management; CNCF Interfaces, Adoption | 0 | 2 | 🔨 Backstage (ADR-0034, playbook 08) | Catalogue coverage; time to a new service from a template |
| PE-05 | Architecture management (ADRs, open questions) | ITIL Architecture Management | 3 | 3 | ✅ ADRs, open questions, Claude threads | Open questions older than 30 days |

## Engineering Productivity

| ID | Function | Sources | Level | Target | Agent | KPIs |
|---|---|---|---|---|---|---|
| EP-01 | [Change enablement (standard, normal, emergency changes)](design-change-incident-problem.md#change-enablement-ep-01) | ITIL Change Enablement; DORA change failure rate | 3 | 4 | ✅ PR + CI + Argo CD, merge policy, gated skill PRs (ADR-0044); 🔨 `change_risk` crew tool that classifies every gitops PR (standard / normal / always-human) and a standard-change catalogue | Change failure rate; % standard changes; review wait time |
| EP-02 | Release and deployment management | ITIL Release Management, Deployment Management; DORA | 2 | 4 | ✅ image digests pinned by CI, Argo sync; 🔨 auto-merge of allow-listed bump classes, release notes per week | Deployment frequency; lead time for changes; failed deployment recovery time; rework rate |
| EP-03 | CI/CD and pipeline health | ITIL Software Development and Management; DORA | 2 | 3 | ✅ GitHub Actions on every repo; 🔨 CI health in the scorecard (flaky jobs, duration, red `main`) | CI success rate; median duration; time `main` is red |
| EP-04 | Developer and agent environments (devbox, dev containers, harness configs) | Platform Engineering golden paths; CNCF Adoption | 3 | 3 | ✅ devbox (ADR-0033), Remote Control, OpenCode delegate config | Time from thread to first PR; permission denials per run |
| EP-05 | Engineering and agent metrics (DORA, agent effectiveness, intervention) | DORA five metrics; ITIL Measurement and Reporting | 0 | 3 | 🔨 deterministic `ops_metrics` job from a metrics catalogue: GitHub API, Argo history, Grafana alert history, gateway and Langfuse | DORA five, labelled human/agent/bot; agent task success, retry and intervention rate; approval latency; agent-made change failure rate |
| EP-06 | Knowledge management (handbook, playbooks, run reviews) | ITIL Knowledge Management | 3 | 4 | ✅ handbook, playbooks, run reviews; 🔨 stale-page check (pages contradicting live config) | Pages older than 90 days in active domains; broken links |
| EP-07 | Design review: independent cross-model review of design PRs, with the author's disposition | ITIL Service Design, Architecture Management; architecture review boards | 2 | 3 | ✅ manual reviews pasted from ChatGPT; 🔨 `review-pr` on the devbox through the gateway alias `review` ([ADR-0046](../../decisions/0046-cross-model-review-of-design-changes.md), playbook 17) | Design PRs reviewed; findings accepted / adjusted / rejected; cost per review |

## Security Operations

| ID | Function | Sources | Level | Target | Agent | KPIs |
|---|---|---|---|---|---|---|
| SEC-01 | Vulnerability management (images, dependencies, cluster config) | ITIL Information Security Management; CSF Identify, Protect | 1 | 3 | ✅ Dependabot alerts; 🔨 image and config scan (Trivy in CI or a CronJob) and a weekly `vuln_digest` crew tool that opens bump PRs | Open critical/high findings; age of oldest critical |
| SEC-02 | Secrets and identity hygiene (tokens, keys, expiry, rotation) | ITIL Information Security Management; CSF Protect | 2 | 3 | ✅ SOPS + age, scoped tokens, gitleaks, push protection; 🔨 token-expiry register checked weekly (metadata only, never values) | Credentials expiring in 30 days; rotations overdue |
| SEC-03 | Access review and least privilege (RBAC, GitHub, gateway keys, agent identities) | ITIL Information Security Management; CSF Govern, Protect | 2 | 3 | ✅ read-only agent roles (ADR-0042); 🔨 agent identity and permission inventory (wave 1), monthly `access_review` tool diffing bindings against Git (waves 2-4) | Bindings not in Git; roles wider than their card |
| SEC-04 | Supply chain and policy as code (pinned digests, admission policy, SBOMs) | CSF Protect; SLSA | 1 | 3 | ✅ digests pinned, never hand-typed; 🔨 admission policy in audit mode, SBOMs from CI | Unpinned images; policy violations |
| SEC-05 | Security monitoring and audit | CSF Detect, Respond | 0 | 2 | 🔨 k8s audit log to Loki with a few alert rules (exec, secret reads, RBAC changes) | Audit alerts per week; time to review |

## FinOps

| ID | Function | Sources | Level | Target | Agent | KPIs |
|---|---|---|---|---|---|---|
| FIN-01 | Cost visibility and allocation (model spend by key, alias, provider, agent, function; tokens; power) | FinOps Inform; ITIL Service Financial Management | 1 | 3 | ✅ gateway per-key spend, manual OpenRouter export; 🔨 baseline in `ops_metrics` from wave 1, then the `cost_report` tool (wave 5): spend per key → function → team, power estimate per node | % spend attributed to a function; spend per week |
| FIN-02 | Unit economics (cost per investigation, per PR, per game day) | FinOps Inform, Optimize | 1 | 3 | 🔨 same tool, using Langfuse traces | Cost per unit, trend |
| FIN-03 | Optimisation (model per task, caching, right-sizing) | FinOps Optimize | 2 | 3 | ✅ aliases, ADR-0039 (proposed), right-size PRs; 🔨 monthly alias review with replay eval | Cache hit ratio; $ saved per change |
| FIN-04 | Budgets, anomalies and governance | FinOps Operate | 2 | 3 | ✅ per-key `max_budget`, `CrewsBudgetLow`; 🔨 daily spend anomaly rule | Budget alerts; anomalies caught before the budget |

## Continual improvement (process owner: me)

| ID | Function | Sources | Level | Target | Agent | KPIs |
|---|---|---|---|---|---|---|
| CI-01 | Measurement and reporting (metrics catalogue, weekly scorecard, monthly ops review, quarterly maturity review; see [operating reviews](runbook-operating-reviews.md)) | ITIL Measurement and Reporting; CNCF Measurement | 1 | 4 | ✅ weekly capacity report; 🔨 metrics catalogue (definitions, units, windows, missing data, provenance) and `ops_scorecard` posted by Hermes every Monday | Scorecard published on time; KPIs defined and baselined |
| CI-02 | Continual improvement (DMAIC projects, run reviews, toil reduction) | ITIL Continual Improvement; Lean Six Sigma DMAIC; SRE toil | 2 | 4 | ✅ run reviews, game-day learning loop (ADR-0044); 🔨 `improvement` crew: control-chart signals → DMAIC project → PRs | Projects opened and closed; KPI shift after Control; toil hours |
| CI-03 | Risk management (risk register: single points of failure, expiring things, untested paths) | ITIL Risk Management; CSF Govern | 1 | 2 | 🔨 risk register page fed by SEC-02, SRE-06 and open questions | Open high risks; risks without an owner |

## Agent lifecycle

| ID | Function | Sources | Level | Target | Agent | KPIs |
|---|---|---|---|---|---|---|
| AGT-01 | [Agent lifecycle management](reference-agent-lifecycle.md): design, build, test, approve, deploy, operate, evaluate, improve, retire every agent, crew and tool (owner: `platform-engineering`; the AI Factory builds its golden path in wave 6) | ITIL Service Design, Service Validation and Testing, Release Management; ITIL Version 5 AI governance | 2 | 4 | ✅ gated skill PRs, game-day evals, GitOps deploys; 🔨 function card for every agent (wave 1), permission inventory, retirement checklist, golden path (wave 6) | Agents with a card and owner (target 100%); cost per successful task per agent; agents with an eval suite |

## Not covered on purpose

Portfolio, project, supplier, relationship, workforce, organisational change and strategy management are company practices with no real work in a one-person lab. They come back when the AI Factory has products and customers.
