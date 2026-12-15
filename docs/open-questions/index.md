---
type: reference
title: Open questions
description: Decisions not yet made, with current leaning; each closes with an ADR.
domain: meta
status: active
visibility: public
reuse: lab-specific
created: 2026-10-20
updated: 2026-12-15
---

# Open questions

| Question | Domain | Leaning | Decided in |
|---|---|---|---|
| Custom domain for the site | github | Later; use `ssaav5-ai-labs.github.io/handbook` for now | Playbook 01 |
| Primary handbook editor | workstation | OpenKnowledge for handbook, Obsidian for career vault | Playbook 00, step 6 |
| Models behind each gateway alias | ai-stack | Cheapest that fits, checked against current OpenRouter prices | Playbook 00, step 4 |
| Where Hermes runs | ai-stack | On k3s as its own pod (no Docker socket); the laptop has no room (8 GB) | [ADR-0023](../decisions/0023-hermes-on-k3s-pod-as-sandbox.md) (accepted) |
| Virtual key for OpenCode | ai-stack | Move OpenCode to its own virtual key once the gateway has TLS; it keeps the master key until then | Playbook 06 |
| Default coding harness | ai-stack | OpenCode (any model); Claude Code optional | Playbook 00 |
| SRE agent framework: CrewAI vs LangGraph | ai-stack | CrewAI, with tools as MCP servers so it stays swappable | [ADR-0027](../decisions/0027-crewai-crews-as-mcp-tools.md) (accepted) |
| Uses for the Raspberry Pi 3s | proxmox | Uptime Kuma for outside-the-cluster checks; DNS later. No QDevice (ADR-0013) | After playbook 05 |
| AI factory architecture | ai-factory | First product is an IDP on plain Backstage; catalog from one taxonomy in Git | [ADR-0034](../decisions/0034-plain-backstage-for-the-idp.md), [ADR-0035](../decisions/0035-catalog-metadata-from-one-taxonomy-in-git.md) (proposed) |
| Proxmox provisioning | proxmox | OpenTofu (bpg/proxmox) + cloud-init template | [ADR-0014](../decisions/0014-provision-proxmox-vms-opentofu-bpg-provider.md) |
| k3s topology (nodes, HA, storage) | k3s | Three servers with embedded etcd behind kube-vip, heavy apps on `k3s-03`; local-path storage | [ADR-0015](../decisions/0015-k3s-embedded-etcd-server-and-agent.md), [ADR-0031](../decisions/0031-k3s-three-servers-behind-kube-vip.md) (proposed) |
| GitOps controller | platform | Argo CD, slim and self-managed, app-of-apps from `homelab-gitops` | [ADR-0019](../decisions/0019-gitops-with-argo-cd-app-of-apps.md) (accepted) |
| Secrets management | platform | SOPS + age in Git, KSOPS in Argo CD; age key in the password manager | [ADR-0020](../decisions/0020-secrets-in-git-with-sops-age-ksops.md) (accepted) |
| Move `homelab-infra/.env` (k3s token) into SOPS | platform | Yes, with the lab age key | Playbook 05, Part B |
| TLS for lab services on the LAN (the gateway is plain HTTP) | platform | A lab CA with cert-manager, trusted on Windows and in dev containers, together with lab DNS on a Pi | With the DNS question |
| Private access to the lab's web UIs from the phone when away | platform | Tailscale with the Kubernetes operator, nothing public; Grafana is already reachable in the cloud. Now also needed to reach the devbox (ADR-0033) away from home | Playbook 06 |
| Gateway virtual keys and spend database | ai-stack | One virtual key per client with its own budget; a small Postgres on k3s | Playbook 06 (Hermes is the second client) |
| k3s control-plane metrics (scheduler, controller manager, etcd) | k3s | Off for now; expose with k3s server flags if a problem needs them (mind the 10k-series budget) | When needed |
| Self-manage CoreDNS with anti-affinity (k3s re-creates it with 1 replica on restart; `install.sh` re-scales it) | k3s | Later; `install.sh` re-scales the embedded CoreDNS to 2 replicas for now (not anti-affined, so it could co-locate) | |
| Grafana Cloud contact points, policies and dashboards as code | platform | Dashboards move to Git in roadmap wave 2 as part of the observability kit (SRE-08), synced by CI like alert rules ([ADR-0026](../decisions/0026-grafana-managed-alert-rules-synced-from-git-by-ci.md)); tool (Terraform `grafana` provider, Grafana's API from CI, or Grafana Foundation SDK for templates) chosen then. Contact points and policies follow when they grow | [Roadmap wave 2](../domains/operating-model/roadmap.md) |
| How the SRE agents read metrics and logs | ai-stack | A scoped Grafana Cloud read token behind an MCP server, never in a transcript | [ADR-0028](../decisions/0028-agent-read-access-through-upstream-mcp-sidecars.md) (accepted) |
| Observability stack | platform | Grafana Cloud free tier through Alloy (`k8s-monitoring` chart); rules in Git imported by CI into Grafana-managed rules; alerts to Slack. Self-hosted VictoriaMetrics when a third node arrives | [ADR-0021](../decisions/0021-grafana-cloud-for-monitoring.md) (accepted, amended by [ADR-0026](../decisions/0026-grafana-managed-alert-rules-synced-from-git-by-ci.md)), playbook 05 |
| Site generator after MkDocs Material's maintenance ends (Nov 5, 2026) | meta | Stay on MkDocs 1.6.1 (pinned); evaluate Zensical | Zensical blog/plugin parity |
| Third Proxmox node | proxmox | `pve03`, i7-12700T, 32 GB, joined 2026-11-07 | [ADR-0030](../decisions/0030-three-node-proxmox-cluster.md) |
| What to do with pve03's spare ~17 GB | proxmox | Keep free until Backstage (playbook 08) is sized; candidates: grow `k3s-03`, self-host Langfuse (ADR-0012) or VictoriaMetrics (ADR-0021) | After playbook 08 |
| Scored evaluations for agent reports | ai-stack | Scored chaos game days: ground truth from injected faults, timings from data, an LLM judge for the RCA, three cycles | [ADR-0041](../decisions/0041-chaos-game-days-score-and-improve-agents.md) (accepted), playbook 10 |
| A shared lab-reader ClusterRole | ai-stack | Rename when a third reader appears | Playbook 07b |
| The crew's k8s-mcp can't read `applications.argoproj.io` — no way to check Argo CD app health from within a crew | ai-stack | Open a read-only issue upstream; a home-grown MCP tool as fallback | Playbook 07 follow-up |
| Hermes' fallback when `investigate_alert` errors is untested — drill 5a's self-heal was too fast to catch the crew-down window | ai-stack | Trigger a follow-on alert with a fake crew URL, or add a readiness probe that reports 503 for the crew-down window | Playbook 07b |
| Which fault classes `lab-remediate` may fix unattended outside `chaos-lab` | ai-stack | `llm-gateway` and `monitoring` after one clean game-day run review; never `hermes`, `sre`, `argocd` | [ADR-0040](../decisions/0040-guarded-auto-remediation-with-circuit-breaker.md) (accepted), playbook 10 |
| Drill 6 (budget) is untested — walked through the scenario but never fired a real budget exhaustion | ai-stack | Run a real budget-limit hit by lowering `max_budget` to $0.01 with a one-hour window, then restore | Playbook 07b |
| How job alerts reach the job-search agent | career | A dedicated Gmail set as the LinkedIn primary email (2SV via authenticator, Yahoo secondary, alerts only), read over IMAP through the egress proxy with `BODY.PEEK`, only the LinkedIn alert sender. Never LinkedIn itself | [ADR-0036](../decisions/0036-job-search-agent-finds-human-applies.md) (accepted), playbook 09 |
| Where the job-search agent writes drafts in `career-vault` | career | `job-search/drafts/` (private career-vault, not `main` of any public repo) | [ADR-0036](../decisions/0036-job-search-agent-finds-human-applies.md) (accepted), playbook 09 |
| [Fine-tune a small or quantized model (QLoRA) on game-day episodes for remediation decisions?](fine-tune-remediation-model.md) | ai-stack | Not yet: collect episodes first (about 10 per three-cycle run, hundreds needed); replay-evaluate `local` and small models before training anything | After several game days |
| [A GPU server or a Mac for local inference and fine-tuning?](gpu-server-vs-mac.md) | ai-stack | A used 24 GB CUDA card in a new Linux tower as a k3s GPU node; not a Mac or Strix Halo (prefill, vLLM, QLoRA). Buy only after the replay eval | After the replay eval |
| Where the weekly KPI history lives (for scorecards and control charts) | operating-model | A few custom series pushed to Grafana Cloud (charts for free, mind the series budget), plus the weekly JSON committed for replay | Roadmap wave 1 (playbook 12) |
| Version watcher: Renovate or a crew tool | operating-model | Renovate CLI as a CronJob with a GitHub App that can only open PRs (mature, digest pinning built in); a crew tool only if Renovate can't handle the lab's digest-pinning rules | Roadmap wave 3 |
| Admission policy engine | operating-model | Built-in ValidatingAdmissionPolicy (no pods) in audit mode; Kyverno only if mutation or reports are needed | Roadmap wave 4 |
| Where problem records and DMAIC projects live | operating-model | Handbook pages under the operating-model domain (public, linked from the catalogue); GitHub issues only as a work queue | Roadmap wave 2 |
