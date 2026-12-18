---
type: reference
title: Playbook catalog
description: Every AI-first setup playbook across the lab's repos, in the order they run.
domain: meta
status: active
visibility: public
reuse: portable
created: 2026-10-20
updated: 2026-12-18
---

# Playbook catalog

Each playbook is a few manual steps plus one prompt. See [how the agent runs them](https://github.com/ssaav5-ai-labs/handbook/blob/main/playbooks/RUNNING.md).

| #   | Playbook                                                                                                                                                                            | Repo                           | Depends on | Status          |
| --- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------ | ---------- | --------------- |
| 00  | [Workstation + knowledge capture](https://github.com/ssaav5-ai-labs/handbook/blob/main/playbooks/00-workstation-knowledge/PLAYBOOK.md)                                              | handbook, workstation          | none       | done 2026-10-22 |
| 01  | [GitHub organization + publish handbook](https://github.com/ssaav5-ai-labs/handbook/blob/main/playbooks/01-github-foundation/PLAYBOOK.md)                                           | handbook                       | 00         | done 2026-10-23 |
| 02  | [Two-node Proxmox cluster and the k3s VMs](https://github.com/ssaav5-ai-labs/handbook/blob/main/playbooks/02-proxmox/PLAYBOOK.md)                                                   | homelab-infra                  | 01         | done            |
| 02b | [Grow the lab to three nodes: pve03's storage and backups, k3s-03, three k3s servers behind kube-vip](https://github.com/ssaav5-ai-labs/handbook/blob/main/playbooks/02b-third-node/PLAYBOOK.md) | homelab-infra, homelab-gitops | 03, 04 | done 2026-11-09 |
| 02c | [Move the dev containers to a devbox VM on pve03](https://github.com/ssaav5-ai-labs/handbook/blob/main/playbooks/02c-devbox/PLAYBOOK.md) | homelab-infra, workstation | 02b (Part A) | done 2026-11-20 |
| 03  | [k3s cluster: server + agent, zram; three servers when a third node joins](https://github.com/ssaav5-ai-labs/handbook/blob/main/playbooks/03-k3s/PLAYBOOK.md)                       | homelab-infra                  | 02         | done 2026-10-29 |
| 04  | [Argo CD from Git (app-of-apps), secrets with SOPS + age](https://github.com/ssaav5-ai-labs/handbook/blob/main/playbooks/04-argocd/PLAYBOOK.md)                                     | homelab-gitops                 | 03         | done 2026-10-29 |
| 05  | [Monitoring with Grafana Cloud, the LLM gateway on k3s, traces to Langfuse Cloud](https://github.com/ssaav5-ai-labs/handbook/blob/main/playbooks/05-monitoring-gateway/PLAYBOOK.md) | homelab-gitops                 | 04         | done 2026-11-04 |
| 06  | Hermes on k3s (sandboxed)                                                                                                                                                           | homelab-gitops, homelab-agents | 05         | done 2026-11-08 |
| 07  | [SRE management agents (CrewAI over MCP tools)](https://github.com/ssaav5-ai-labs/handbook/blob/main/playbooks/07-sre-crews/PLAYBOOK.md)                                                                                                                               | homelab-agents, homelab-gitops | 06         | done 2026-11-13 |
| 08  | AI dev factory                                                                                                                                                                      | ai-factory                     | 05         | planned         |
| 09  | [Job-search agent: finds and drafts, you apply](https://github.com/ssaav5-ai-labs/handbook/blob/main/playbooks/09-job-search/PLAYBOOK.md) | homelab-job-search (private; was homelab-agents), homelab-gitops | 07 | done 2026-11-19, paused 2026-12-15 |
| 10  | [Self-improving remediation loop: chaos game days that score the SRE agents](https://github.com/ssaav5-ai-labs/handbook/blob/main/playbooks/10-chaos-remediation-loop/PLAYBOOK.md) | homelab-agents, homelab-gitops | 07, 02c | done 2026-12-07 |
| 11  | [Game day 2: show the agents learning, through gated skill PRs](https://github.com/ssaav5-ai-labs/handbook/blob/main/playbooks/11-game-day-2-skill-learning/PLAYBOOK.md) | homelab-agents, homelab-gitops | 10 | done 2026-12-17 ([report](../domains/ai-stack/report-chaos-game-day-2.md)) |
| 12  | Engineering intelligence: owners, metrics catalogue, weekly scorecard, cost and identity baselines ([roadmap wave 1](../domains/operating-model/roadmap.md#wave-1-engineering-intelligence-playbook-12)) | homelab-agents, homelab-gitops | 07 | planned |
| 13  | Reliability: user-facing SLOs, observability kit, problem reviews, restore drills, audit log (wave 2) | homelab-agents, homelab-gitops | 12 | planned |
| 14  | Governed autonomy: change guardrails, standard changes, change risk, version watcher (wave 3) | homelab-agents, homelab-gitops | 13 | planned |
| 15  | Security and risk: scans, access reviews, admission policy, risk register (wave 4) | homelab-agents, homelab-gitops | 14 | planned |
| 16  | Continuous optimisation: unit economics, DMAIC crew, maturity review (wave 5) | homelab-agents, homelab-gitops | 15 | planned |
| 17  | [Cross-model design review: the `review` alias and the devbox `review-pr` script](https://github.com/ssaav5-ai-labs/handbook/blob/main/playbooks/17-cross-model-review/PLAYBOOK.md) | handbook, homelab-gitops | 02c, 05 | planned |

06's skills live in `homelab-agents`; `homelab-gitops` deploys both 06 and 07. 07's code lives in `homelab-agents` (not `ai-factory`).
