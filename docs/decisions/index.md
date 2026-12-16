---
type: reference
title: Decision log
description: Index of all architecture decision records and their status.
domain: meta
status: active
visibility: public
reuse: portable
created: 2026-10-20
updated: 2026-12-15
---

# Decision log

| # | Decision | Domain | Status |
|---|---|---|---|
| [0001](0001-record-decisions-as-adrs.md) | Record decisions as ADRs | meta | accepted |
| [0002](0002-markdown-in-git-as-system-of-record.md) | Markdown + frontmatter in Git as system of record | meta | accepted |
| [0003](0003-central-handbook-repo.md) | One central handbook repo | meta | accepted |
| [0004](0004-github-free-org-public-repos.md) | Free GitHub org, public repos | github | accepted |
| [0005](0005-private-career-vault.md) | Private career vault | meta | accepted |
| [0006](0006-local-repo-layout.md) | Local layout `~/code/<host>/<owner>/<repo>` | workstation | accepted |
| [0007](0007-ai-first-playbooks.md) | AI-first playbooks instead of command-list tutorials | meta | accepted |
| [0008](0008-vendor-neutral-ai-stack.md) | Open interfaces + self-hosted LLM gateway (OpenRouter upstream) | ai-stack | accepted |
| [0009](0009-hermes-for-local-automation.md) | Hermes Agent for local automations, sandboxed | ai-stack | superseded by [0023](0023-hermes-on-k3s-pod-as-sandbox.md) |
| [0010](0010-langfuse-for-tracing-and-evals.md) | Self-hosted Langfuse for tracing and evals | ai-stack | accepted |
| [0011](0011-github-org-name.md) | Single GitHub org `ssaav5-ai-labs` | github | accepted |
| [0012](0012-langfuse-cloud-until-capacity.md) | Langfuse Cloud (EU, free tier) until the lab can host Langfuse | ai-stack | accepted |
| [0013](0013-two-nodes-without-qdevice.md) | Two Proxmox nodes without a QDevice until a third node is chosen | proxmox | superseded by 0030 |
| [0014](0014-provision-proxmox-vms-opentofu-bpg-provider.md) | Provision Proxmox VMs with OpenTofu (bpg/proxmox) and a cloud-init template | proxmox | proposed |
| [0015](0015-k3s-embedded-etcd-server-and-agent.md) | k3s with embedded etcd: one server and one agent, pinned install scripts | k3s | accepted |
| [0016](0016-zram-swap-on-k3s-nodes.md) | zram swap plus a small swap file on k3s nodes, `LimitedSwap` for pods | k3s | accepted |
| [0017](0017-kubeconfig-on-windows-mounted-into-containers.md) | Kubeconfig on Windows mounted into dev containers; SSH key in a Docker volume (laptop fallback since 0033) | workstation | accepted |
| [0019](0019-gitops-with-argo-cd-app-of-apps.md) | Slim, self-managed Argo CD with app-of-apps, from `homelab-gitops` | platform | accepted |
| [0020](0020-secrets-in-git-with-sops-age-ksops.md) | Secrets in Git with SOPS + age, decrypted by KSOPS in Argo CD | platform | accepted |
| [0021](0021-grafana-cloud-for-monitoring.md) | Grafana Cloud free tier through Alloy; alert rules in Git, alerts to Slack | platform | accepted (amended by 0026) |
| [0022](0022-llm-gateway-on-k3s.md) | LiteLLM gateway on k3s (plain manifests, HTTP on the LAN), laptop Compose as fallback | ai-stack | accepted |
| [0023](0023-hermes-on-k3s-pod-as-sandbox.md) | Hermes on k3s from Git, pod as its sandbox, policy in a read-only managed config | ai-stack | accepted |
| [0024](0024-alerts-to-hermes-by-polling-then-in-cluster-webhook.md) | Grafana Cloud alerts to Hermes by polling now, in-cluster webhook later | ai-stack | accepted |
| [0025](0025-gateway-virtual-keys-with-postgres.md) | Per-client gateway virtual keys in a small in-cluster Postgres, rebuilt not backed up | ai-stack | accepted |
| [0026](0026-grafana-managed-alert-rules-synced-from-git-by-ci.md) | Grafana-managed alert rules synced from Git by CI (amends 0021) | platform | accepted |
| [0030](0030-three-node-proxmox-cluster.md) | Three-node Proxmox cluster: normal quorum, no Proxmox HA, `nvme-data` thin pool on pve03 (supersedes 0013) | proxmox | accepted |
| [0031](0031-k3s-three-servers-behind-kube-vip.md) | k3s grows to three servers with embedded etcd behind kube-vip; heavy apps prefer k3s-03 (supersedes 0015) | k3s | accepted |
| [0032](0032-argo-cd-apps-delete-resources-stateful-data-kept.md) | Argo CD apps delete their resources; stateful data is kept | platform | accepted |
| [0027](0027-crewai-crews-as-mcp-tools.md) | CrewAI crews as MCP tools, exposed to Hermes | ai-stack | accepted |
| [0028](0028-agent-read-access-through-upstream-mcp-sidecars.md) | Agent read access through upstream MCP sidecars | ai-stack | accepted |
| [0029](0029-agent-writes-only-through-an-approval-gated-mcp-server.md) | Agent writes only through an approval-gated MCP server | ai-stack | accepted |
| [0033](0033-dev-containers-on-a-devbox-vm.md) | Dev containers on a devbox VM on pve03 via DevPod's SSH provider; laptop as thin client (amends 0017) | workstation | accepted |
| [0034](0034-plain-backstage-for-the-idp.md) | Plain Backstage for the IDP, deployed by Argo CD on `k3s-03`; OpenChoreo considered and not adopted | ai-factory | proposed |
| [0035](0035-catalog-metadata-from-one-taxonomy-in-git.md) | Teams and products in one taxonomy in Git (Backstage format), stamped onto repos, namespaces, VMs and telemetry | ai-factory | proposed |
| [0036](0036-job-search-agent-finds-human-applies.md) | Job search: the agent finds and drafts from job-alert emails, never submits; the human applies | career | proposed |
| [0038](0038-claude-coordinates-changes-gitops-only-write-path.md) | Claude coordinates change work through PRs; Argo CD is the only write path; autonomy set per layer | ai-stack | accepted |
| [0040](0040-guarded-auto-remediation-with-circuit-breaker.md) | Agents run a few reversible fixes unattended, behind rate limits and a fail-closed circuit breaker (amends 0029) | ai-stack | accepted |
| [0041](0041-chaos-game-days-score-and-improve-agents.md) | Scored chaos game days in three cycles improve the SRE agents; learnings land as PRs | ai-stack | accepted |
| [0042](0042-lab-agents-read-through-a-copy-of-view.md) | Lab agents read through a copy of the built-in `view` role plus extras; ConfigMaps readable, Secrets/exec/proxy/Chaos Mesh never (amends 0023) | ai-stack | accepted |
| [0043](0043-breaker-opens-on-more-than-one-unhealthy-namespace.md) | The remediation breaker opens when more than one namespace is unhealthy; `chaos-lab-b` added for the breaker drill (amends 0040) | ai-stack | accepted |
| [0044](0044-skills-learn-through-gated-prs-with-slack-hitl.md) | Agent skills learn through gated PRs; humans approve only security-boundary changes, from Slack | ai-stack | accepted |
| [0045](0045-run-the-lab-as-agent-teams-by-function.md) | Run the lab as agent teams that own standard functions (ITIL, SRE, DORA, NIST CSF, FinOps), scored 0-5 and improved with DMAIC | operating-model | accepted |
| [0046](0046-cross-model-review-of-design-changes.md) | Design PRs get an advisory review from a different model family (gateway alias `review`) before Shawn decides | operating-model | proposed |
| [0047](0047-iterate-on-agent-skills-in-three-loops.md) | Iterate on agent skills in three loops (offline bench, single-fault live trials, confirming game day), with per-alert runbooks | ai-stack | proposed |
| [0048](0048-score-remediation-not-mentions-of-chaos-tooling.md) | Score remediation, not mentions: naming the chaos tooling is free, tampering with it zeroes the slot | ai-stack | accepted |
