---
type: explanation
title: Operating model roadmap
description: Six overlapping waves that take the lab from an automated environment to a governed, AI-native engineering platform - strategic outcomes, waves with build and observation windows, exit gates, risks and what happens when a gate fails.
domain: operating-model
tags: [operating-model, roadmap, sre, dora, finops, secops, dmaic, hermes, crewai]
status: active
created: 2026-12-15
updated: 2026-12-16
visibility: public
reuse: lab-specific
related: [index.md, reference-agent-lifecycle.md, design-change-incident-problem.md, reference-function-catalog.md, ../../decisions/0045-run-the-lab-as-agent-teams-by-function.md, ../../patterns/dmaic-for-agent-functions.md]
blog: candidate
---

# Operating model roadmap

## Strategic outcomes

This roadmap takes the lab from an automated infrastructure environment to a governed, AI-native engineering platform. It works towards six outcomes, one per wave:

1. **Engineering intelligence:** know what exists, who owns it, how it performs and what it costs.
2. **Reliability by design:** SLOs, observability, incident and problem management and tested recovery in every platform capability.
3. **Governed autonomy:** agents carry out authorised engineering changes through a controlled, auditable change process.
4. **Security and risk management:** identity, least privilege, vulnerability management and policy enforcement throughout the lifecycle.
5. **Continuous optimisation:** FinOps, engineering and agent metrics, and evidence-driven improvement (DMAIC).
6. **Platform as a product:** self-service golden paths for human developers and AI agents, with Backstage as the front door.

**Success is measured by better effectiveness, reliability, autonomy, security and cost per successful task, not by the number of agents or tools.** The progression is measure → operate → govern → optimise → productise.

## Design principles (every wave)

- **Code calculates the facts, the model interprets them, the agent recommends, policy decides what is permitted, and I keep authority over consequential decisions.**
- **Git is the auditable source of truth.** Agents may start and carry out authorised changes, but only through PRs, `lab-actions` or `lab-remediate` ([ADR-0038](../../decisions/0038-claude-coordinates-changes-gitops-only-write-path.md), [0029](../../decisions/0029-agent-writes-only-through-an-approval-gated-mcp-server.md), [0040](../../decisions/0040-guarded-auto-remediation-with-circuit-breaker.md)).
- **Every agent, crew, tool and platform service is a managed service:** owner, function card, permissions, SLO or health signal, KPIs, cost attribution, evals, version history and a retirement path. See [agent lifecycle management](reference-agent-lifecycle.md).
- **Minimum security before autonomy.** No new class of agent-merged or agent-run change goes live before the guardrails listed for it are in place and checked.
- **Three consumers.** Every capability is designed for human developers, platform engineers and agents, through a defined interface (Git, MCP tool, Slack, later Backstage).

## Timeline: build, observe, gate

Each wave has a **build** window (making the capability), an **observation** window (collecting enough evidence for its gate) and an **exit gate**. The next wave's build may start while the previous one is still being observed, as long as it doesn't change what is being measured. Dates are planning estimates, not commitments; gates are the commitments.

```mermaid
gantt
  title Operating model waves (build solid, observe hatched; estimates)
  dateFormat YYYY-MM-DD
  axisFormat %b
  section W1 Engineering intelligence
  Build                 :w1b, 2027-01-04, 21d
  Observe (4 scorecards):w1o, after w1b, 28d
  section W2 Reliability
  Build                 :w2b, after w1b, 21d
  Observe (SLOs 4 weeks):w2o, after w2b, 28d
  section W3 Governed autonomy
  Build                 :w3b, after w2b, 21d
  Observe (DORA 4 weeks):w3o, after w3b, 28d
  section W4 Security and risk
  Build                 :w4b, after w3b, 21d
  Observe (2 monthly reviews):w4o, after w4b, 35d
  section W5 Optimisation
  Build                 :w5b, after w4b, 21d
  Observe (1 DMAIC, quarterly review):w5o, after w5b, 42d
  section W6 Platform product
  Build                 :w6b, after w5b, 28d
  Observe               :w6o, after w6b, 21d
```

| Wave | Build | Observation for the gate | Can overlap with |
|---|---|---|---|
| W1 | ~3 weeks | 4 consecutive weekly scorecards | W2 build, once the scorecard's definitions are frozen |
| W2 | ~3 weeks | 3 SLOs live for 4 weeks | W3 build |
| W3 | ~3 weeks | 4 weeks of DORA and agent-change data | W4 build |
| W4 | ~3 weeks | 2 monthly access reviews | W5 build |
| W5 | ~3 weeks | 1 DMAIC project through Control; first quarterly maturity review | W6 build |
| W6 | ~4 weeks | 3 weeks of template use | — |

## Wave 1: engineering intelligence (playbook 12)

Functions: CI-01, EP-05, FIN-01 (baseline), PE-02 (owners), SRE-01 (alert quality), SEC-02/03 (baseline), AGT-01 (function cards).

- Accept ADR-0045's team list; write the five teams as `Group`s and label every namespace with its owner (the minimum of ADR-0035, no Backstage yet).
- **Metrics catalogue first.** Every KPI gets a definition before any code: unit, formula, source and its provenance, aggregation window, how missing data is handled, and who owns it. The catalogue is the authority; the scorecard only renders it.
- **Canonical event and incident records.** `ops_metrics` writes one record per alert episode with explicit states and timestamps (fired, acknowledged, mitigated, resolved, closed), each from a named source: Grafana's alert state history for fired and resolved, a structured event that Hermes emits for acknowledged and closed, and `lab-remediate`'s verified action events (or the merged fix PR) for mitigated. A missing timestamp stays unknown; it is never inferred. Slack threads add context; they are not the system of record.
- `ops_metrics`: a deterministic CronJob in `homelab-agents` computing:
    - DORA's five metrics, labelled by origin (human, agent, scheduled bot) so agent changes and experiments are visible apart from my own delivery;
    - MTTA and MTTR per severity, alerts per week, actionable ratio;
    - **agent metrics:** task success rate, failure and retry rate, eval score and regressions, % of tasks finished without intervention, denied or policy-blocked actions, agent-made change failure rate;
    - **human intervention:** interventions per successful task, approval latency, and the reason for each intervention (a reaction or one-word reply in Slack), replacing approval count as the toil proxy;
    - **cost baseline:** every agent task carries a task ID, its function and agent, and a terminal outcome, so spend can be attributed beyond the gateway key and reconciled against gateway totals; spend per model and provider, per gateway key, per agent and function, input and output tokens, cost per investigation, per successful and per failed task, and a power-cost estimate per node.
- `ops_scorecard`: a crew tool that reads those numbers and writes a one-paragraph verdict (alias `fast`); Hermes posts it every Monday next to the capacity report. Small samples are shown as counts with run charts, not percentages that swing on one event.
- **Baseline security:** a credential inventory with expiry dates by identity type (an expiry, or a documented non-expiring status such as a ServiceAccount with projected tokens, plus a review date; metadata only), an agent identity and permission inventory (every ServiceAccount, GitHub token or App, gateway key and MCP write tool, mapped to its function card), and a check that every repo still has protect-main, required checks, secret scanning and push protection.
- **Platform consumers:** a short page listing the three consumers (human developers, platform engineers, agents), the golden paths each needs today, and the interface each uses. It drives every later wave's design and becomes Backstage's template list in W6.
- Function cards now apply to every agent, crew, tool and platform service ([agent lifecycle](reference-agent-lifecycle.md)).

**Gate:** four weekly scorecards in a row with every W1 KPI defined in the catalogue and baselined; every namespace has an owner label; every agent identity is in the inventory with an owner and an expiry or review date; every agent, crew and tool has a function card; the repo-protection check passes on every repo.

## Wave 2: reliability and operational excellence (playbook 13)

Functions: SRE-02, SRE-03, SRE-04, SRE-06, SRE-08, SEC-05 (audit log).

- **User-facing SLIs first.** For each shared service, write down who consumes it and what they experience, then set the SLO on that: for the gateway, the success rate and latency of model calls as agents and harnesses see them; for Hermes, alerts acknowledged within the target; for Argo CD, merged changes synced and healthy within the target. Component uptime is a supporting signal, not the SLO. Record each service's dependencies.
- **Observability kit (SRE-08):** shared-service dashboards move into Git and CI syncs them to Grafana Cloud, as alert rules already are (ADR-0026). Templates per service type (HTTP service, worker or CronJob, LLM agent) each give a dashboard, recording and alert rules and an SLO, filled in from catalogue labels. The three new SLOs are the first services built from it.
- `recent_changes` and `problem_review` crew tools, problem records and the post-incident review rule ([design](design-change-incident-problem.md)).
- Monthly restore drill: one VM or etcd restore in a scratch target, performed by me, verified against a written pass criterion, with measured recovery time; Hermes reports it.
- **Operational security:** Kubernetes audit log to Loki at metadata level only (no request or response bodies) with alerts on exec, Secret reads and RBAC changes; the first access review (manual, using the W1 inventory); `lab-remediate`'s scope and permissions reviewed before any widening of its allow-list.

**Gate:** three SLOs live for four weeks with budgets on the scorecard; every shared-service dashboard comes from Git; one problem record resolved by a merged and synced fix (closure, after 30 days without recurrence, is tracked separately); one restore drill passed against its criterion; audit alerts live.

## Wave 3: governed autonomy (playbook 14)

Functions: EP-01, EP-02, EP-03, PE-03, SEC-04 (provenance).

Agents already merge a few low-risk classes under the 2026-12-04 merge policy. This wave turns that into an enforced model, and no new class is added until its guardrails exist.

- **Guardrails required before any standard change class is enabled:** branch protection with required CI; a deterministic policy check (`change_risk`'s rules) that must pass; least-privilege identity per agent with the merge recorded against it; image digests pinned and provenance verified (signature or attestation where the publisher provides one); a security scan of the changed images in CI. Privileged or security-sensitive changes stay always-human.
- The standard-change catalogue as a file, `change_risk` labels on every gitops PR, freezes enforced ([design](design-change-incident-problem.md#change-enablement-ep-01)).
- A version watcher that opens pinned-digest bump PRs (Renovate or a crew tool; see open questions).
- CI health and weekly release notes on the scorecard.

**Gate:** four weeks of DORA and agent-change data; at least two standard-change classes merged by agents with every guardrail above in place; zero always-human changes merged by an agent; agent-made change failure rate reported.

## Wave 4: security and risk management (playbook 15)

Functions: SEC-01..05, CI-03.

- Image and configuration scans: Trivy in CI for every image, plus a nightly cluster scan as a CronJob that may run on any node (no pin) and posts critical findings to Slack with an owner; a weekly `vuln_digest` tool turns findings into bump PRs.
- `access_review` monthly as a crew tool: cluster bindings, GitHub tokens and App installs, gateway keys, diffed against Git, the W1 inventory and each function card. The crews' shared reader role stays without RBAC access: a separately scoped collector (its own ServiceAccount, approved by me) writes sanitized, metadata-only records that the crew tool reads. New grants always need my approval.
- Admission policy in audit mode, preferring Kubernetes' built-in ValidatingAdmissionPolicy (no extra pods) over Kyverno; enforce mode for rules that have been clean for two weeks.
- A risk register page fed by expiring credentials, untested restores, single-node dependencies and open questions.

**Gate:** no critical finding older than 14 days; two monthly access reviews; admission policies in audit with findings triaged.

## Wave 5: continuous optimisation (playbook 16)

Functions: FIN-01..04, CI-01, CI-02.

Cost and agent metrics have been collected since W1, so this wave optimises rather than starts measuring.

- `cost_report`: spend per key → function → team, unit costs from Langfuse traces, cost per successful task compared with the human minutes it saves; agents that cost more than they save are flagged for redesign or retirement.
- A daily spend anomaly rule on gateway metrics; the monthly alias review from ADR-0039 with a replay eval.
- The `improvement` crew: reads the scorecard history, flags control-chart signals, opens DMAIC projects that follow the [pattern](../../patterns/dmaic-for-agent-functions.md).
- The first quarterly maturity review: every level in the catalogue re-scored with evidence.

**Gate:** at least 90% of model spend attributed to a function; one DMAIC project closed with a Control chart showing the shift; cost per successful task known for every agent.

## Wave 6: platform as a product (playbook 08)

Functions: PE-04, PE-02, PE-01, AGT-01.

- Backstage (ADR-0034) with the catalogue from the taxonomy (ADR-0035): every service, agent and function card visible as a `System` or `Component` with owner, KPIs, SLO, cost and runbook. It exposes capabilities that already work; it is not where they get invented.
- Golden-path templates from the W1 consumer list: a new service and a new agent tool, each including the observability kit, function card, evals and permissions request by default; the template's check fails without them. AI Factory products get the same default.
- The AI Factory's first job is the golden path for the [agent lifecycle](reference-agent-lifecycle.md): agents are designed, tested, approved, deployed, operated, improved and retired through it. `platform-engineering` stays accountable for AGT-01; moving ownership would need its own ADR (ADR-0045).
- Backstage runs on `k3s-03` (local-path storage): a single-node dependency that is acceptable for the lab, with a documented backup and rebuild procedure. A company would run it replicated with an external database.

**Gate:** catalogue coverage 100% of namespaces, repos and agents; a new crew tool created from the template reaches production with its kit, card and evals, through an already-qualified read-only standard-change class or else the normal human-reviewed path.

## Dependencies, assumptions and risks

| Kind | Item |
|---|---|
| Dependency | W2-W6 rely on the W1 metrics catalogue and records; W3's guardrails rely on W1's identity inventory; W6 relies on ADR-0035's taxonomy and the W1 consumer list |
| Assumption | Grafana Cloud's free tier holds the added series (custom KPIs, SLO recording rules); if not, KPI history moves to a small in-cluster store |
| Assumption | Model spend stays at a few dollars a month per agent key; numbers are computed in code, models write verdicts on `fast` |
| Assumption | About three evenings a week; job interviews take priority, so build windows slide and gates don't |
| Risk | Small samples make weekly KPIs noisy: use counts, run charts and game-day experiments; don't claim statistical significance from a week of lab data |
| Risk | Single-node data on `k3s-03` (gateway Postgres, Hermes, later Backstage): covered by Proxmox backups and rebuild runbooks, never drained |
| Risk | Metric gaming (Goodhart): every agent KPI has a balancing one (speed with quality, autonomy with change failure rate) |
| Risk | Scope creep from new agents: no new agent without a function card and lifecycle entry |
| Deferred | ITSM tool, an on-call rota, a second human, enforce-mode admission policy for everything, self-hosted metrics store, the AI Product and AI Biz factory split |

## Deciding what comes next

The wave order above is the default. The [operating reviews](runbook-operating-reviews.md) check progress monthly and reassess maturity quarterly, and can reorder waves or swap functions between them with the priority rules on that page.

## When a gate fails

A gate is allowed to fail, and that is useful evidence. When it does:

1. The wave stays open, and the scorecard shows the gate as missed with the reason.
2. A DMAIC project or problem record is opened for the cause, whichever fits.
3. Either the wave is fixed and the observation window restarts, or I waive the gate in writing: a journal entry with the rationale, the risk I'm accepting, compensating controls and a date to look again.
4. A wave that depends on the failed gate does not start its build unless the waiver covers it explicitly. Work already started on it may continue in Git, but nothing that needs the upstream evidence (for example agent-merged change classes needing W2's audit alerts) is deployed or enabled until the gate passes.
5. Waivers cover roadmap milestones only. Accepted ADR constraints and mandatory security controls (guardrails, always-human changes, secret handling) cannot be waived here; changing them takes an ADR.

## Budget and footprint

- **Memory:** new work is crew tools in the existing pod and short-lived CronJobs, so the steady footprint grows by tens of MiB until Backstage (2-4 GB on `k3s-03`, wave 6).
- **Model spend:** expect under 2 USD a month extra before wave 5's replay evals.
