---
type: reference
title: Observability inventory
description: Every lab service with its dashboards, alert rules, SLI/SLO, metrics, logs and runbooks - what exists, the gaps and the target per service. SRE-08's evidence for the maturity review.
domain: platform
tags: [observability, monitoring, grafana-cloud, dashboards, alerting, slo, sre-08]
status: active
created: 2026-12-16
updated: 2026-12-16
visibility: public
reuse: lab-specific
related: [reference-monitoring.md, runbook-alerts.md, ../operating-model/reference-function-catalog.md, ../operating-model/roadmap.md, ../operating-model/runbook-operating-reviews.md, ../../decisions/0026-grafana-managed-alert-rules-synced-from-git-by-ci.md]
---

# Observability inventory

One row per service: what we can see, what alerts us, and what's missing. Owned by `sre` (function **SRE-08**). It is the evidence for SRE-08's level in the [quarterly maturity review](../operating-model/runbook-operating-reviews.md) and the work list for the wave 2 observability kit ([roadmap](../operating-model/roadmap.md#wave-2-reliability-and-operational-excellence-playbook-13)).

**How it's kept current:** update the row in the same PR that adds or changes a dashboard, alert rule, SLO or service. Each quarter, check it against a read-only pull from Grafana Cloud (Viewer token; dashboards, rule groups, active series by job and namespace, Loki volume by namespace). Last pulled: **2026-12-16**.

## Coverage summary (2026-12-16)

| Measure | Now | Target (end of wave 2) |
|---|---|---|
| Services with the full kit (dashboard from Git + alerts + SLO/SLI + runbook) | 0 of 13 | 3 shared services (gateway, Hermes, Argo CD); all by wave 6 |
| Lab dashboards | 1 (LiteLLM, edited in the UI) | Every shared-service dashboard from Git |
| Dashboards edited only in the UI | 1 | 0 |
| Alert rules in Git (ADR-0026) | 20 of 20 | 100% |
| Alert rules with a `runbook_url` | 5 of 20 (chaos-lab only) | 100% |
| Services exposing their own app metrics | 3 (LiteLLM, Argo CD, chaos loadgen) | Every agent and shared service |
| SLOs | 1 (chaos-lab, 99% loadgen success) | 4 (+ gateway, Hermes, Argo CD) |
| Alert routing | One Slack contact point, no child routes | Routes by severity and owner team |

## Services

Kit: **D** dashboard from Git · **A** alert rules · **S** SLI/SLO · **R** runbook. ✅ in place · ◐ partial · ❌ missing.

| Service (namespace) | Owner | D | A | S | R | Alerts today | App metrics | Logs (24 h) | Gap → target |
|---|---|---|---|---|---|---|---|---|---|
| Cluster and nodes (`kube-system`, nodes) | platform-engineering | ◐ | ✅ | ❌ | ◐ | LabSilent, NodeNotReady, NodeDiskFilling, NodeSwapping, PodCrashLooping | node-exporter, kube-state, cAdvisor, kubelet | ~2.4 MB (Traefik, CoreDNS) | Node/cluster dashboard in Git; runbook links on rules |
| Argo CD (`argocd`) | platform-engineering | ❌ | ✅ | ❌ | ✅ | ArgoCDAppOutOfSync, ArgoCDAppUnhealthy | `argocd_app_*` (115 series) | ~53 MB, 6x the next namespace | Dashboard; SLO "merged change synced and healthy within target" (W2); check log noise |
| LLM gateway (`llm-gateway`: LiteLLM, Postgres) | sre | ◐ | ✅ | ❌ | ✅ | LiteLLMDown, PostgresDown, OpenRouterCreditsLow, LiteLLMFallbackUsed, Hermes/CrewsBudgetLow | `litellm_*` (249 series) | ~5.6 MB | Move "LiteLLM Prod v2" into Git; SLO on model-call success and latency (W2) |
| Hermes (`hermes`) | sre | ❌ | ◐ | ❌ | ✅ | HermesDown, HermesBudgetLow | none (kube-state only) | ~0.1 MB | Ack-time SLI from Hermes events (W1/W2); dashboard; app metrics |
| SRE crews and MCP servers (`sre`: crews, grafana-mcp, k8s-mcp, lab-actions, lab-remediate) | sre | ❌ | ◐ | ❌ | ✅ | SreCrewsDown, CrewsBudgetLow | none | ~8.5 MB | LLM-agent kit: task success, tool errors, breaker state, cost per task |
| Chaos lab (`chaos-lab`, `chaos-lab-b`) | sre | ❌ | ✅ | ✅ | ✅ | ChaosLabBurnFast/Slow, TrafficFailing, OOMKilled, PodNotReady | `loadgen_*` | ~0.3 MB | SLO dashboard in Git (none exists; rules only); confirm `chaos-lab-b` still needed |
| Chaos tooling (`chaos-mesh`, `chaos`: runner, eval) | sre | ❌ | ❌ | ❌ | ◐ | none | none | ~2.1 MB | Health alert on runner/eval job failure |
| Monitoring (`monitoring`: Alloy) | sre | ❌ | ◐ | ❌ | ✅ | LabSilent (indirect) | Alloy self-metrics | ~3.5 MB | Alloy health and series-budget panel |
| Job search (`career`, paused) | engineering-productivity | ❌ | ❌ | ❌ | ✅ | none | none | none in 24 h | Worker/CronJob kit when resumed (failed-run alert) |
| Rum journal (`rum-journal`) | AI Factory product | ❌ | ❌ | ❌ | ❌ | none | none | 0 | HTTP kit when it becomes a product |
| GitOps support (`sops-canary`, `agent-access`) | platform-engineering | — | ❌ | — | ◐ | none | — | — | Alert if the SOPS canary fails to decrypt |
| Grafana Cloud stack itself | sre | ✅ (provisioned) | — | — | — | Grafana's own usage and cardinality dashboards | — | — | Keep; watch the series budget |

## What exists in Grafana Cloud

- **Dashboards: 54.** 1 lab dashboard (LiteLLM Prod v2, UI-edited). 11 provisioned by Grafana Cloud (billing, usage insights, cardinality). 2 incident/IRM insight dashboards. 40 generic dashboards installed by the Asserts app (most for stacks the lab doesn't run: MySQL, Kafka, MongoDB, JVM, Redis). The Kubernetes Monitoring app's views are app pages, not dashboards.
- **Alert rules: 20 lab rules**, all from Git (`homelab-gitops/platform/monitoring/rules.yaml`, groups `lab` 15 and `chaos-lab` 5). Plus ~395 Asserts-managed rules (98 alerting, 297 recording) and one leftover Mimir ruler rule, `PlaybookTest`.
- **Contact points:** `slack`, and a webhook used by Grafana's insight processor. The notification policy has the default receiver only.
- **Metrics:** ~6,100 active series over ~300 metric names. By job: kube-state-metrics ~3,000, cAdvisor ~900, kubelet ~700, node-exporter ~600, recording-rule outputs ~390, LiteLLM ~250, Argo CD ~115, loadgen 9.
- **Logs:** 12 namespaces in Loki. Argo CD (~53 MB a day) dominates.

## Cleanup found by the first pull

- Delete the leftover `PlaybookTest` Mimir rule.
- Decide whether the Asserts dashboards and rules stay (they add ~390 recording series) or the app is turned off.
- Check why Argo CD logs ~53 MB a day (log level).
- Confirm `chaos-lab-b` is still wanted.
