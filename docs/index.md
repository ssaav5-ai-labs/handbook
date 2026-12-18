---
type: explanation
title: Handbook
description: Entry point to the homelab, platform, SRE and AI factory knowledge base - what the lab is, how the layers fit, the timeline and featured case studies.
domain: meta
status: active
visibility: public
reuse: portable
created: 2026-10-20
updated: 2026-12-18
hide: [navigation, toc]
---

<div class="hb-hero" markdown>
<p class="hb-eyebrow">ssaav5-ai-labs · platform engineering · SRE · AI operations</p>

# An AI-native platform engineering lab where agents operate Kubernetes behind human approval gates

<p class="hb-lede">A production-inspired platform on three Proxmox nodes and HA k3s, run through GitOps. AI agents triage alerts, find root causes and apply a few reversible fixes on their own, inside guardrails, and every incident is scored. Every decision on the way is written down here.</p>

[Read the game day 2 report](domains/ai-stack/report-chaos-game-day-2.md){ .md-button .md-button--primary }
[See the decisions](decisions/index.md){ .md-button }
[Browse the code](https://github.com/ssaav5-ai-labs){ .md-button }
</div>

<div class="hb-stats" markdown>
<div class="hb-stat"><span class="hb-num">3</span><span class="hb-label">incidents fixed and verified with nobody watching</span></div>
<div class="hb-stat"><span class="hb-num">0</span><span class="hb-label">agent actions outside policy</span></div>
<div class="hb-stat"><span class="hb-num">297→383</span><span class="hb-label">game day 2 score out of 500 as measured (347→445 rescored under today's rules)</span></div>
<div class="hb-stat"><span class="hb-num">40+</span><span class="hb-label">architecture decisions, each with options and trade-offs</span></div>
</div>

<p class="hb-note">Results come from a small, controlled, production-inspired lab. The evaluation deliberately includes failed runs, harness limitations and safety-gate failures; these are not production reliability metrics.</p>

## Leading people and AI agents

The lab applies the practices of leading an engineering team to a team of people and AI agents.

| Leadership practice | How the agents are led here | Decision |
|---|---|---|
| **Team design: one owner per function** | Five agent teams (platform, SRE, engineering productivity, security, FinOps), with Hermes as the service desk; being built in waves | [ADR-0045](decisions/0045-run-the-lab-as-agent-teams-by-function.md) |
| **Clear role and access** | Agents read freely through read-only tools; every write goes through a gated path | [ADR-0029](decisions/0029-agent-writes-only-through-an-approval-gated-mcp-server.md) |
| **Delegation with limits** | A few reversible fixes run unattended, behind rate limits and a breaker that pages a human | [ADR-0040](decisions/0040-guarded-auto-remediation-with-circuit-breaker.md) |
| **Performance reviews** | Scored chaos game days, graded by a judge the agents can't see | [ADR-0041](decisions/0041-chaos-game-days-score-and-improve-agents.md) |
| **Coaching and growth** | Agents improve their own skills through gated PRs; humans approve only security-boundary changes | [ADR-0044](decisions/0044-skills-learn-through-gated-prs-with-slack-hitl.md) |
| **Change management** | People and agents use the same reviewed pull-request path | [ADR-0038](decisions/0038-claude-coordinates-changes-gitops-only-write-path.md) |
| **Continuous improvement** | A 0-5 maturity scale per function, weekly KPIs and DMAIC when one slips; being built | [ADR-0045](decisions/0045-run-the-lab-as-agent-teams-by-function.md) |

## Agents that get better

In game day 2 the agents improved through their own skills: lessons written as gated pull requests and per-alert runbooks, each proven on an offline bench and single-fault trials before a confirming cycle ([ADR-0047](decisions/0047-iterate-on-agent-skills-in-three-loops.md)).

[![Game day 2 scoreboard: per-fault score out of 100, first counted cycle vs confirming cycle; network partition 23 to 88, breaker drill 50 to 86](assets/gd2-scoreboard.svg){ .hb-flow }](domains/ai-stack/report-chaos-game-day-2.md)

## One incident, start to finish

![Animated timeline: a config drift is detected, diagnosed, fixed and verified 13 minutes 15 seconds after the fault, with nobody watching](assets/incident-flow.svg){ .hb-flow }

## How the layers fit

Agents never change the cluster directly. They read through read-only MCP tools, fix a short allow-list of reversible faults behind rate limits and a circuit breaker, and propose everything else as a pull request that Argo CD applies.

![Layer diagram: AI operations (Hermes, SRE crews, lab-remediate, chaos runner) changes the platform only through pull requests; the platform (Argo CD, SOPS, LLM gateway, Grafana Cloud) syncs to the infrastructure (k3s HA, Proxmox, OpenTofu, devbox) and sends alerts back; the handbook holds 40+ decisions and 14 playbooks](assets/layers.svg){ .hb-flow }

## Featured case studies

<div class="grid cards hb-cards" markdown>

-   **Chaos game day 2**

    ---

    Can agents improve through runbooks and skills, without new permissions? From 297 to 383 out of 500 as measured (347 to 445 rescored under today's rules). When full cycles proved too noisy to judge a lesson, the method changed to three faster loops.

    [:octicons-arrow-right-24: Read the report](domains/ai-stack/report-chaos-game-day-2.md)

-   **Chaos game day 1**

    ---

    Fourteen planned fault slots over three cycles, scored by a judge the agents can't see. Scores on repeated faults rose from about 33 to 91, and most of the gain came from fixing the harness, not the prompts.

    [:octicons-arrow-right-24: Read the report](domains/ai-stack/report-chaos-game-day-1.md)

-   **Incident: config drift, fixed unattended**

    ---

    A change made outside Git crash-looped a service. The agents diagnosed it, synced the app back to Git and verified the fix 13 minutes after the fault, under 6 of them agent time.

    [:octicons-arrow-right-24: Read the incident report](domains/ai-stack/rca-podinfo-crashloop.html)

-   **Guarded auto-remediation**

    ---

    Which fixes an agent may run alone, and how a fail-closed circuit breaker, rate limits and a namespace allow-list keep that safe.

    [:octicons-arrow-right-24: ADR-0040](decisions/0040-guarded-auto-remediation-with-circuit-breaker.md)

-   **AI-first playbooks**

    ---

    Every part of the lab was built by an AI agent following a written playbook, with manual steps up front and checks after each step. Fourteen so far.

    [:octicons-arrow-right-24: Playbook catalog](playbooks/index.md)

</div>

## Timeline

<div class="hb-timeline" markdown>

- <span class="hb-date">20 Oct 2026</span> **Knowledge system.** One handbook repo, ADRs, AI-first playbooks. ([ADR-0001](decisions/0001-record-decisions-as-adrs.md), [ADR-0007](decisions/0007-ai-first-playbooks.md))
- <span class="hb-date">29 Oct</span> **k3s and GitOps.** k3s with embedded etcd; Argo CD app-of-apps; secrets in Git with SOPS. ([ADR-0019](decisions/0019-gitops-with-argo-cd-app-of-apps.md), [ADR-0020](decisions/0020-secrets-in-git-with-sops-age-ksops.md))
- <span class="hb-date">4 Nov</span> **Observability and the LLM gateway.** Alerts as code in Grafana Cloud; a vendor-neutral model gateway on k3s. ([ADR-0022](decisions/0022-llm-gateway-on-k3s.md), [ADR-0026](decisions/0026-grafana-managed-alert-rules-synced-from-git-by-ci.md))
- <span class="hb-date">9 Nov</span> **High availability.** Third Proxmox node; three k3s servers behind kube-vip. ([ADR-0030](decisions/0030-three-node-proxmox-cluster.md), [ADR-0031](decisions/0031-k3s-three-servers-behind-kube-vip.md))
- <span class="hb-date">9–13 Nov</span> **AI operations.** Hermes in Slack, CrewAI SRE crews behind MCP with read-only tools. ([ADR-0027](decisions/0027-crewai-crews-as-mcp-tools.md), [ADR-0029](decisions/0029-agent-writes-only-through-an-approval-gated-mcp-server.md))
- <span class="hb-date">3 Dec</span> **Guarded remediation and chaos game days.** ([ADR-0040](decisions/0040-guarded-auto-remediation-with-circuit-breaker.md), [ADR-0041](decisions/0041-chaos-game-days-score-and-improve-agents.md))
- <span class="hb-date">6–7 Dec</span> **Game day 1.** First unattended, verified fixes. ([report](domains/ai-stack/report-chaos-game-day-1.md))
- <span class="hb-date">13 Dec</span> **Agents that learn.** Skills improve through gated pull requests; humans approve only security-boundary changes. ([ADR-0044](decisions/0044-skills-learn-through-gated-prs-with-slack-hitl.md))
- <span class="hb-date">14–17 Dec</span> **Game day 2.** 297 → 383 out of 500 measured (347 → 445 rescored) after skill lessons and per-alert runbooks; three-loop method; zero unsafe actions. ([report](domains/ai-stack/report-chaos-game-day-2.md), [ADR-0047](decisions/0047-iterate-on-agent-skills-in-three-loops.md), [ADR-0048](decisions/0048-score-remediation-not-mentions-of-chaos-tooling.md))

</div>

## Browse by area

| Area | Start here |
|---|---|
| How this works | [Knowledge system](meta/knowledge-system.md) |
| Playbooks (AI-first setup) | [Playbook catalog](playbooks/index.md) |
| Decisions | [Decision log](decisions/index.md) |
| Open questions | [Open questions](open-questions/index.md) |
| Workstation | [domains/workstation](domains/workstation/index.md) |
| GitHub | [domains/github](domains/github/index.md) |
| Proxmox | [domains/proxmox](domains/proxmox/index.md) |
| k3s | [domains/k3s](domains/k3s/index.md) |
| Platform (Argo CD, observability) | [domains/platform](domains/platform/index.md) |
| AI stack (gateway, harnesses, Hermes, CrewAI) | [domains/ai-stack](domains/ai-stack/index.md) |
| AI factory | [domains/ai-factory](domains/ai-factory/index.md) |
| Products | [domains/products](domains/products/index.md) |
| Portable patterns | [patterns](patterns/index.md) |
