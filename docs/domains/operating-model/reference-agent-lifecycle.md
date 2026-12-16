---
type: reference
title: Agent lifecycle management
description: The lifecycle every agent, crew, tool and agent-facing platform service goes through - design, build, test, approve, deploy, operate, evaluate, improve, retire - with what each stage requires and where it already exists in the lab.
domain: operating-model
tags: [agents, lifecycle, governance, evals, hermes, crewai, mcp]
status: active
created: 2026-12-15
updated: 2026-12-15
visibility: public
reuse: portable
related: [index.md, reference-function-catalog.md, roadmap.md, ../../decisions/0045-run-the-lab-as-agent-teams-by-function.md, ../../decisions/0044-skills-learn-through-gated-prs-with-slack-hitl.md, ../../decisions/0041-chaos-game-days-score-and-improve-agents.md, ../ai-stack/howto-add-agent-action.md, ../ai-stack/howto-promote-hermes-skill.md]
blog: candidate
---

# Agent lifecycle management

Function **AGT-01** in the [catalogue](reference-function-catalog.md#agent-lifecycle). Every agent (Hermes skill, crew, crew tool, scheduled agent job) and every platform service agents depend on (gateway, MCP servers, `lab-remediate`) is a managed engineering workload with an owner and a lifecycle. Today the pieces are spread over several ADRs; this page joins them, and in wave 6 the AI Factory turns it into a golden path.

| Stage | Required before moving on | In the lab today | To build |
|---|---|---|---|
| **Design** | Function card: owner, purpose and scope, trigger, inputs, outputs, autonomy level, KPIs; a risk class (read-only, proposes, acts with approval, acts unattended) | Function card defined ([operating model](index.md#function-card)) | Card required for every agent from wave 1 |
| **Build** | Prompts, skills, tools and config versioned in Git; model by alias, never a vendor ID (ADR-0008) | ✅ `homelab-agents`; Hermes skills in `hermes-skills/` (git-sync); harness skills in `.agents/skills`; aliases | — |
| **Test** | Unit tests for tools; scenario evals and a regression replay that no score may drop (ADR-0044's eval gate) | ✅ eval gate for skills, game days | Replay suite per crew tool |
| **Approve** | Permissions request matched to the risk class; security checks; policy validation; for skill PRs, ADR-0044's replay and blinding checks, boundary classification and human approval of security-boundary changes, with proposer and merger kept separate; a human for anything on ADR-0038's always-human list | ✅ RBAC by PR, gated skill PRs | Permission inventory (wave 1), `change_risk` (wave 3) |
| **Deploy** | Containers: image pinned by digest, deployed by Argo CD. Skills: merged to `hermes-skills/`, synced by git-sync. Scheduled jobs: defined in Git | ✅ containers and skills; Hermes cron jobs are still set by hand (`hermes cron edit`), a known exception | Hermes cron in Git |
| **Operate** | Health signal or SLO, dashboard from the observability kit, a budgeted gateway key for model callers only (deterministic tools and services get none), cost attribution, runbook | Partly: budgets, some alerts | LLM-agent kit template (wave 2), cost per agent (wave 1) |
| **Evaluate** | Task success, failure and retry rate, eval score, intervention rate, cost per successful task, safety (denied actions, breaker trips) | Game-day scores | `ops_metrics` agent metrics (wave 1) |
| **Improve** | Changes as gated PRs, re-evaluated before merge; DMAIC for KPI drift | ✅ ADR-0044, run reviews | Improvement crew (wave 5) |
| **Retire** | Remove the tool or skill; revoke identities and keys it owns alone, but for shared ones (the crews pod's ServiceAccount and gateway key) check the remaining consumers first; I confirm revocation of external credentials and do any SOPS edits; keep its records and traces for audit; update the catalogue | Ad hoc (job search paused 2026-12-15) | Retirement checklist in the template (wave 6) |

**Rules**

- No agent runs without a function card and an owner.
- An agent's autonomy can rise one level only with evidence from its Evaluate stage and a clean run review, and never above ADR-0038's ceiling for its layer. Passing these lifecycle checks does not by itself make an agent eligible for promotion or automated merge.
- An agent that costs more per successful task than the human time it saves is redesigned or retired, once wave 5 has defined how human time is valued and a minimum sample. An agent with no successful tasks is reviewed, not divided by zero; mandatory reliability and security functions are exempt from retirement on cost alone.
- Retirement is a change like any other: linked PRs that remove code, dedicated identities and keys, plus my confirmation that external credentials are revoked.
