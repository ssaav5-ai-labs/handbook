---
type: explanation
title: Operating model roadmap
description: Six waves that take the lab's functions from today's maturity to the targets, each a playbook with a measurable exit gate - measure first, then SRE, change, security, cost and improvement, then the IDP.
domain: operating-model
tags: [operating-model, roadmap, sre, dora, finops, secops, dmaic, hermes, crewai]
status: draft
created: 2026-12-15
updated: 2026-12-15
visibility: public
reuse: lab-specific
related: [index.md, reference-function-catalog.md, ../../decisions/0045-run-the-lab-as-agent-teams-by-function.md, ../../patterns/dmaic-for-agent-functions.md]
blog: candidate
---

# Operating model roadmap

Each wave becomes one AI-first playbook (ADR-0007) with a measurable exit gate. A wave starts only when the previous gate is met or I waive it in writing. IDs refer to the [function catalogue](reference-function-catalog.md).

**Measure first.** Wave 1 builds the scorecard, because nothing after it can show improvement without a baseline. That is also the order DMAIC asks for.

```mermaid
gantt
  title Operating model waves (planned, adjusted at each gate)
  dateFormat YYYY-MM-DD
  axisFormat %b
  section Measure
  W1 Scorecard and owners            :w1, 2027-01-04, 21d
  section Build
  W2 SRE: SLOs, problems, restores   :w2, after w1, 21d
  W3 Change and release              :w3, after w2, 21d
  W4 Security operations             :w4, after w3, 21d
  W5 FinOps and DMAIC                :w5, after w4, 21d
  section Platform product
  W6 Backstage IDP (playbook 08)     :w6, after w5, 28d
```

## Wave 1: measure (playbook 12, "ops scorecard")

Functions: CI-01, EP-05, PE-02 (owners only), SRE-01 (alert quality).

- Accept ADR-0045 and the team list; write the five teams as `Group`s and label every namespace with its owner (the minimum of ADR-0035, no Backstage yet).
- `ops_metrics`: a deterministic CronJob in `homelab-agents` that computes each KPI with a baseline: the five DORA metrics from the GitHub API and Argo CD history, MTTA and MTTR from Grafana alert history and Hermes threads, alerts per week and actionable ratio, spend per gateway key, and my approvals per week as the toil proxy.
- `ops_scorecard`: a crew tool that reads those numbers and writes a one-paragraph verdict (alias `fast`); Hermes posts it every Monday next to the capacity report.
- A function-card README template in `homelab-agents`, used by every tool from here on.
- Pull forward from wave 4: a credential-expiry list (metadata only), because a token in use expires in early 2027.

**Gate:** four weekly scorecards in a row; every KPI in the catalogue marked for wave 1 has a baseline; every namespace has an owner label.

## Wave 2: SRE foundations (playbook 13)

Functions: SRE-03, SRE-04, SRE-06, SRE-08, SRE-02 (scope review).

- SLOs for the gateway, Hermes and Argo CD as recording and burn-rate rules in Git (the `chaos-lab` SLO is the template), within the Grafana Cloud series budget.
- **Observability kit (SRE-08):** dashboards for infrastructure and shared services (Proxmox, k3s, Argo CD, gateway, Hermes, crews) move into Git and CI syncs them to Grafana Cloud, the way alert rules already sync (ADR-0026). Templates per service type (HTTP service, worker or CronJob, LLM agent) each give a dashboard, recording and alert rules and an SLO, filled in from the namespace's catalogue labels. The three new SLOs are the first services built from the kit.
- `problem_review` crew tool: groups the month's incidents by fault signature, draws the Pareto, opens problem records as handbook pages or issues and proposes fix PRs.
- Monthly restore drill: one VM or etcd restore in a scratch target, timed, reported by Hermes.
- Decide the open question on which namespaces `lab-remediate` may touch outside `chaos-lab`, using game-day evidence.

**Gate:** three SLOs live for four weeks with budgets shown on the scorecard; every shared-service dashboard comes from Git; one problem record closed by a merged fix; one restore drill reported.

## Wave 3: change and release (playbook 14)

Functions: EP-01, EP-02, EP-03, PE-03.

- A standard-change catalogue: PR classes that are pre-approved and merged by an agent on green CI (right-size, pinned bumps of non-boundary images, docs, learnings-only skill PRs). Everything else is a normal change; ADR-0038's "always human" list stays human.
- `change_risk` crew tool: labels every `homelab-gitops` PR standard, normal or always-human from its diff (namespaces, kinds, RBAC, CRDs, secrets touched) and comments the blast radius.
- A version watcher that opens pinned-digest bump PRs (Renovate or a crew tool; see open questions).
- CI health and weekly release notes on the scorecard.

**Gate:** DORA trend for four weeks; at least two standard-change classes merged by agents with change failure rate measured; zero always-human changes merged by an agent.

## Wave 4: security operations (playbook 15)

Functions: SEC-01..05, CI-03.

- Image and configuration scans (Trivy in CI and a nightly CronJob scheduled on `k3s-03`); a weekly `vuln_digest` tool that turns findings into bump PRs.
- `access_review` monthly: cluster bindings, GitHub tokens and app installs, gateway keys, diffed against Git and each function card.
- Admission policy in audit mode, preferring Kubernetes' built-in ValidatingAdmissionPolicy (no extra pods) over Kyverno.
- Kubernetes audit log to Loki with a few rules (exec, Secret reads, RBAC changes).
- A risk register page fed by expiring credentials, untested restores and open questions.

**Gate:** no critical finding older than 14 days; two monthly access reviews; audit rules live.

## Wave 5: FinOps and continual improvement (playbook 16)

Functions: FIN-01..04, CI-02.

- `cost_report`: model spend per key → function → team, unit costs (per investigation, per PR, per game day) from Langfuse traces, a power estimate per node.
- A daily spend anomaly rule on the gateway metrics; the monthly alias review from ADR-0039 with a replay eval.
- The `improvement` crew: reads the scorecard history, flags control-chart signals, and opens DMAIC projects that follow the [pattern](../../patterns/dmaic-for-agent-functions.md).
- The first quarterly maturity review: every level in the catalogue re-scored with evidence.

**Gate:** at least 90% of model spend attributed to a function; one DMAIC project closed with a Control chart showing the shift.

## Wave 6: platform as a product (playbook 08)

Functions: PE-04, PE-02, PE-01.

- Backstage (ADR-0034) on `k3s-03` with the catalogue from the taxonomy (ADR-0035); every function card visible as a `System` with its owner, KPIs and runbook.
- Golden-path templates for a new service and a new agent tool (the function card is the template). Each template includes the observability kit by default: a new service ships with its dashboard, alerts and SLO, and the template's check fails without them. AI Factory products get the same default.
- This is the first AI Factory product, and from here the factory's products consume these functions rather than duplicating them.

**Gate:** catalogue coverage 100% of namespaces and repos; every service has its kit dashboard, alerts and SLO; a new crew tool created from the template reaches production through the standard-change path.

## Budget and footprint

- **Memory:** new work is crew tools in the existing pod and short-lived CronJobs, so the steady footprint grows by tens of MiB until Backstage (2-4 GB on `k3s-03`, wave 6).
- **Model spend:** numbers are computed in code; models write verdicts on `fast`. Expect under 2 USD a month extra before wave 5's replay evals.
- **My time:** each wave is about three weeks of evenings, driven from Claude threads and the devbox; job interviews take priority, so dates slide and gates don't.
