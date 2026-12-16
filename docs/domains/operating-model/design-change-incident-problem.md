---
type: explanation
title: Change, incident and problem management
description: How the three core ITSM processes run in the lab - lifecycles, severities and change types, records and where they live, which agent does each step, where a human decides, and how incident, problem and change link up.
domain: operating-model
tags: [itil, change-enablement, incident-management, problem-management, sre, hermes, crewai, dora]
status: draft
created: 2026-12-15
updated: 2026-12-15
visibility: public
reuse: portable
related: [index.md, reference-function-catalog.md, roadmap.md, ../../decisions/0045-run-the-lab-as-agent-teams-by-function.md, ../../decisions/0038-claude-coordinates-changes-gitops-only-write-path.md, ../../decisions/0040-guarded-auto-remediation-with-circuit-breaker.md, ../../decisions/0044-skills-learn-through-gated-prs-with-slack-hitl.md, ../ai-stack/design-chaos-remediation-loop.md, ../platform/runbook-alerts.md]
blog: candidate
---

# Change, incident and problem management

The three ITIL practices that matter most day to day, designed as one loop: **incidents** restore service fast, **problems** find and remove the cause, **changes** carry every fix into the lab safely, and a failed change shows up as an incident. Catalogue rows: [EP-01](reference-function-catalog.md#engineering-productivity) (change), [SRE-02 and SRE-03](reference-function-catalog.md#sre) (incident, problem). Part of [ADR-0045](../../decisions/0045-run-the-lab-as-agent-teams-by-function.md) (accepted).

```mermaid
flowchart LR
  A[Alert] --> I[Incident]
  I -->|workaround from known error| R[Restored]
  I -->|SEV1/2, repeat, or no known fix| P[Problem]
  P -->|root cause + workaround| KE[(Known errors: fault-signatures.yaml + runbooks)]
  KE --> I
  P -->|permanent fix| C[Change: PR]
  C -->|Argo CD sync| L[Lab]
  L -->|failed change| I
  C -->|closes| P
  I -.->|what changed in the last 24 h?| C
```

## Shared rules

- **One write path per kind of action.** Changes are PRs (ADR-0038). Runtime fixes are `lab-remediate` (guarded, ADR-0040) or `lab-actions` (one approval each, ADR-0029). Nothing else writes.
- **Every record has an ID and lives where it is used:** incidents in Slack and the metrics store, problems and reviews in the handbook, changes in GitHub.
- **Numbers come from code.** Timings (MTTA, MTTR, change failure rate) are computed by `ops_metrics` from canonical records built from Grafana history, GitHub and Argo CD, as defined in the metrics catalogue, never estimated by a model. Slack threads are context, not the record.
- **I am the escalation point** (incident commander, problem owner, change authority for normal changes). Agents never decide something on ADR-0038's "always human" list.

## Incident management (SRE-02)

**Goal:** restore service as fast as safely possible. Not to find the root cause; that is problem management.

### Severity

| Severity | Means | Examples | Who leads | Agent may act |
|---|---|---|---|---|
| SEV1 | The lab is down or data is at risk | etcd quorum lost, two nodes NotReady, Argo CD and the gateway both down | Me (Hermes mentions me) | Investigate only; breaker opens |
| SEV2 | A platform service is down for everything that uses it | Gateway, Hermes, Argo CD or monitoring down; an SLO burning fast | Me | Investigate; `lab-actions` with my approval |
| SEV3 | One app or namespace degraded | A crashloop in one namespace, a slow SLO burn | Hermes | `lab-remediate` if the signature matches and the namespace is allow-listed; else propose |
| SEV4 | Warning, no user impact yet | Disk filling, certificate expiry ahead, one replica down of two | Hermes | Report; open a change if needed |

Severity comes from the alert rule's `severity` label (set in Git), raised by Hermes if more than one namespace is affected (the same signal that opens the breaker, ADR-0043).

### Lifecycle

| Step | What happens | Who | Today | To build |
|---|---|---|---|---|
| Detect | Grafana rule fires | Grafana Cloud | ✅ | Alert-quality review (SRE-01) |
| Log | `ops_metrics` writes the canonical incident record (ID = alert fingerprint plus start time, states fired → acknowledged → mitigated → resolved → closed, each timestamped) with a named source per state (Grafana for fired and resolved, Hermes events for acknowledged and closed, verified remediation or the fix PR for mitigated; unknown stays unknown); Hermes opens the Slack thread as the working space and adds context | `ops_metrics`, Hermes | ✅ thread only | Canonical record (wave 1) |
| Categorise and prioritise | Severity, owning team (namespace label), affected SLO | Hermes `alert-triage` skill | Partly | Owner from labels (wave 1) |
| What changed? | List PRs synced to the namespace in the last 24 h and running game days | crew tool | — | `recent_changes` tool (wave 2) |
| Diagnose | Checks, evidence, likely cause | `investigate_alert` crew | ✅ | — |
| Resolve | Known error → its workaround; allow-listed signature → `lab-remediate`; otherwise `lab-actions` with approval or a PR | Hermes, me | ✅ in `chaos-lab` | Wider allow-list by evidence (wave 2) |
| Verify | Alert resolved and SLO recovering | `lab-remediate` verify, Hermes | ✅ | — |
| Close | Summary with timeline, action taken, timings | Hermes | Partly | Fixed close format read by `ops_metrics` |
| Review | SEV1/2, any repeat, or any agent action that failed verify → problem | Hermes flags, I confirm | — | Wave 2 |

**Major incidents (SEV1/2):** Hermes stops proposing fixes, opens the breaker if it isn't open, posts a running timeline in the thread and mentions me. I am incident commander; Hermes is scribe; the crew keeps investigating on request. A post-incident review is required.

**KPIs:** MTTA (alert to Hermes's acknowledged event), MTTR (alert to resolved) per severity, % resolved without me, incidents per week by team, repeat incidents per signature.

## Problem management (SRE-03)

**Goal:** find the root cause of one or more incidents, give incident management a workaround straight away, and remove the cause with a change.

### When a problem is opened

- **Reactive:** every SEV1 and SEV2; the same signature twice in 30 days; an agent action that failed verify; a game-day episode the agents missed.
- **Proactive:** a scorecard trend or control-chart signal pointing at one component, a risk-register item, a near miss I noticed.

### Lifecycle

```mermaid
stateDiagram-v2
  [*] --> New
  New --> Investigating
  Investigating --> KnownError: root cause and workaround found
  KnownError --> FixInChange: fix PR opened
  FixInChange --> Resolved: change merged and synced
  Resolved --> Closed: no recurrence for 30 days
  Resolved --> Investigating: recurs
  Investigating --> Closed: accepted risk (my call, recorded)
```

- **Problem record:** a handbook page per problem (`PRB-NNN`, created in wave 2 with its folder): linked incidents, timeline, evidence, root cause (5 whys or a fishbone, every claim linked to a trace, log or PR), workaround, fix PR, recurrence check. Blameless, written for a reader who wasn't there; a SEV1/2 problem doubles as the post-incident review and, when worth it, a polished HTML RCA.
- **Known-error database:** the symptom signatures in `fault-signatures.yaml` plus runbooks. A known error's workaround becomes usable by incident management only through a gated PR (ADR-0044); a signature's `action` field is a security boundary and needs my approval.
- **Who:** the `problem_review` crew tool (wave 2) drafts: it groups incidents by signature, draws a Pareto of causes, proposes the record and a fix. I own every problem and confirm the root cause.
- **Problems vs DMAIC:** a problem has a specific technical cause ("the gateway OOMs on long contexts"). When the cause is a process or a KPI drifting ("alerts are noisy", "MTTR is rising"), it becomes a [DMAIC project](../../patterns/dmaic-for-agent-functions.md) instead.

**KPIs:** open problems and their age, % of SEV1/2 with a review within 7 days, repeat incidents after a problem is resolved (target 0), known errors added per month.

## Change enablement (EP-01)

**Goal:** get changes into the lab quickly with the right amount of checking. A pull request is the change record, CI and the merge policy are the approval, Argo CD is the deployment, and its sync history is the change log.

### Change types

| Type | What qualifies | Approval | Today | To build (wave 3) |
|---|---|---|---|---|
| Standard | On the standard-change catalogue: right-size PRs (07b), pinned image bumps for components without access changes, docs, learnings-only skill PRs (ADR-0044) | Pre-approved: CI green, an agent merges | ✅ by policy (Shawn, 2026-12-04) | The catalogue as a file that `change_risk` reads |
| Normal | Everything else | Me: PR review, async (I am the change authority; no meetings) | ✅ | Risk label and blast-radius comment on the PR |
| Always human | ADR-0038's list: RBAC or NetworkPolicy widening, `sops` edits, CRD upgrades, PVC delete or move, privileged components, new tokens, `tofu apply`, write tools, scoring code | Me, and the change is applied or merged by me | ✅ | `change_risk` labels it so an agent never merges it |
| Emergency | Restoring service during an incident | Runtime: `lab-remediate` guards or my approval in Slack. If Git must change: PR merged fast, reviewed within 24 h | ✅ runtime | Post-change review note on the PR |

An emergency runtime action never replaces Git: Argo CD will put the cluster back to what Git says, so if the fix must last, it goes in a PR straight after.

### Change risk (`change_risk`, wave 3)

A crew tool runs on every `homelab-gitops` PR and labels it `change:standard`, `change:normal` or `change:always-human`, with a comment listing the blast radius: namespaces and kinds touched, RBAC, CRDs, secrets, storage, nodes affected, and whether a game day or an open incident overlaps. The rules are deterministic (diff paths and kinds); the model only writes the summary. Labels feed the merge policy, so an agent can't merge a PR labelled `always-human`.

### Freezes

No changes to the agents or their tools during a game day (ADR-0044 freezes the harness). No normal changes while the breaker is open or a SEV1/2 is in progress, except the fix itself.

### Measuring

- The five **DORA** metrics, from GitHub and Argo CD (EP-05).
- **Change failure rate:** a change counts as failed if Argo CD reports it degraded, it is reverted, or an incident in the same namespace starts within 24 h and the problem record links to it.
- **Change success rate per type**, so the standard-change catalogue only grows with evidence: a class is added after ten clean normal changes of that kind, and removed after one failure until its problem is closed.
- Weekly **release notes** (merged PRs by team) in the Monday scorecard.

## Where each piece lands on the roadmap

| Wave | Incident | Problem | Change |
|---|---|---|---|
| 1 (measure) | Owner labels, severity in the first line, MTTA/MTTR baseline | — | DORA baseline, change failure rate definition |
| 2 (SRE) | `recent_changes` tool, wider remediation allow-list by evidence | `problem_review`, problem records, PIR rule | — |
| 3 (change) | — | Fix PRs labelled with their problem | Standard-change catalogue file, `change_risk`, freezes enforced |
| 5 (improve) | Control charts on MTTR | Problem trends feed DMAIC | Change success per class drives the catalogue |

## In a team or enterprise setting
This is ITIL's incident → problem → change chain run through GitOps instead of a ticket queue: the PR is the change record and the merge policy the change advisory board, which is how DORA's research says high performers approve changes (peer review and automation, not a weekly CAB). In a company the records would live in the ITSM tool (ServiceNow, Jira Service Management) with agents as its API clients, an on-call rota would replace "me", and the standard-change catalogue would be owned by change management with the same evidence rule for adding classes.
