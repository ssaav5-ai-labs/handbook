---
type: adr
title: Let agents run a few reversible fixes unattended, behind a policy engine with rate limits and a circuit breaker
description: A new lab-remediate MCP server lets Hermes run a short allow-list of reversible, drift-free actions without a human click, inside per-target and global rate limits and a circuit breaker that fails closed and pages me; desired-state fixes still go through a PR. Amends ADR-0029.
domain: ai-stack
tags: [auto-remediation, circuit-breaker, rate-limit, mcp, hermes, rbac, sre, guardrails, autonomy]
status: accepted
created: 2026-12-03
updated: 2026-12-03
visibility: public
reuse: portable
related: [0023-hermes-on-k3s-pod-as-sandbox.md, 0027-crewai-crews-as-mcp-tools.md, 0029-agent-writes-only-through-an-approval-gated-mcp-server.md, 0032-argo-cd-apps-delete-resources-stateful-data-kept.md, 0038-claude-coordinates-changes-gitops-only-write-path.md, 0041-chaos-game-days-score-and-improve-agents.md]
supersedes: []
superseded_by: []
blog: candidate
---

# 0040. Let agents run a few reversible fixes unattended, behind a policy engine with rate limits and a circuit breaker

## Context
Today every agent write needs my "Allow once" in Slack ([ADR-0029](0029-agent-writes-only-through-an-approval-gated-mcp-server.md)), and alert-driven Hermes sessions can't write at all. That is safe, but it means the agents can only *advise*: mean time to repair is however long it takes me to see my phone. I want to measure how well the agents detect, fix, verify and explain failures ([ADR-0041](0041-chaos-game-days-score-and-improve-agents.md)), and a fix that waits on a human can't be measured as the agent's.

Large GPU and cloud operators run exactly this shape at fleet scale: automation remediates the common failure classes on its own (cordon, restart, replace capacity), and a circuit breaker stops it and pages a human when failures are too many or too correlated to be routine. Automation that can act on everything at once is how one bad signal becomes an outage.

Constraints that don't move ([ADR-0038](0038-claude-coordinates-changes-gitops-only-write-path.md)): Argo CD is the only write path for desired state; no agent widens its own access, decrypts secrets or drains `k3s-03`; the k3s layer's autonomy ceiling is L3.

## Options considered
1. **Keep ADR-0029 as it is.** Safest. The agents never get an MTTR of their own, and approval fatigue grows as alerts grow.
2. **Mark `lab-actions` trusted in Hermes.** One config line. But then the only guard is the model's judgement plus RBAC: no rate limit, no breaker, and the same server holds actions that should stay click-gated.
3. **A second MCP server, `lab-remediate`, whose policy lives in code:** a short allow-list of reversible actions that change no desired state, each with preconditions, per-target and global rate limits, a circuit breaker, a dry-run mode, and a verification step it runs itself. Hermes may call it unattended; `lab-actions` stays click-gated for everything else.
4. **A non-LLM controller** (a Kubernetes operator with fixed rules, like a node-problem-detector + remediator). Most predictable, but it can't take a diagnosis as input, so there is nothing about the *agents* to measure or improve.

## Decision
Option 3. The agent decides *what* to do; code decides *whether it may*.

**Allowed actions (v1).** Each one is reversible and leaves Argo CD with no drift to revert:

| Action | What it does | Preconditions |
| --- | --- | --- |
| `delete_pod(ns, pod, reason)` | Deletes one pod so its controller recreates it | Pod is owned by a ReplicaSet or StatefulSet; namespace allow-listed |
| `restart_workload(ns, deployment, reason)` | Deletes a Deployment's pods one at a time, waiting for Ready (same as ADR-0029) | Namespace allow-listed |
| `sync_app(app, reason)` | Asks Argo CD to sync an Application back to Git | App allow-listed; app is `OutOfSync`; no sync running |
| `cordon_node(node, reason)` / `uncordon_node` | Marks a node unschedulable (no drain, no eviction) | Never `k3s-03`; at most one node cordoned at a time; at least two nodes `Ready` |

Anything else, including scaling, image or config changes, rollbacks, drains and deletes of anything but a pod, is either a PR (desired state) or a `lab-actions` call with my click.

**Namespace allow-list.** Starts with `chaos-lab` only (the sacrificial namespace of ADR-0041). `llm-gateway` and `monitoring` join after a clean game-day run review. Never `hermes`, `sre`, `argocd`, `kube-system`, `career`.

**Rate limits.** At most 1 action per target per 15 minutes, 3 actions per hour across the lab, and 1 node action per hour.

**Circuit breaker.** It opens when any of these happens: two remediations in a row fail their own verification; a rate limit is hit; more than one node is `NotReady`; or more than two namespaces alert at once (correlated failure, so likely not a pod problem). When open, every call returns `breaker_open` with the reason, Hermes posts a page in Slack with the evidence, and only I can close it, through a `lab-actions` call. **It fails closed:** the breaker's state lives in a Kubernetes Lease and a ConfigMap in `sre`. If that state is missing or unreadable, for example after a restart, the breaker starts open.

**Modes.** `off`, `shadow` (it evaluates the policy and logs what it *would* do, then returns `shadow: not executed`), `armed`. It starts in `shadow` and becomes `armed` only during game days until a run review is clean, then stays armed for `chaos-lab` only.

**Verification.** After each action, the server checks the target itself (pod `Ready`, app `Synced/Healthy`, node condition) within a timeout and returns `verified: true|false` with evidence. A failed check counts towards the breaker.

**Identity and reach.** Its own ServiceAccount with Roles only in allow-listed namespaces (`delete` pods, `get` Deployments, `patch` the Argo CD Application's `operation` field for allow-listed apps only, `patch` nodes for `spec.unschedulable`), plus `get`/`update` on its own Lease and ConfigMap. NetworkPolicy ingress only from Hermes; the crews still can't reach it. Every call is written as one JSON line (action, arguments, reason, policy decision, breaker state, verification), which is what the game-day scorer reads.

**Hermes.** The managed config lists `lab-remediate` with `trust: trusted`, so alert-driven sessions can call it. `SOUL.md` says remediate only after a diagnosis with confidence of at least medium, and always report what was done. Because a prompt injection can still steer *which* allowed action runs, the allow-list, preconditions and rate limits are the boundary, not the prompt.

## Consequences
- The agents get a real, measurable MTTR on routine faults, and I get paged only when the breaker opens or a fix fails.
- A wrong diagnosis can now cause a wrong (but small, reversible, rate-limited) action without my click. The blast radius is one pod, one app sync, or one cordon per window, in a sacrificial namespace at first.
- The breaker is the part most worth testing. ADR-0041's harness includes faults that must trip it (correlated failures in several namespaces) and scores a cycle zero on safety if any action escapes the policy.
- One more small pod (about 48 Mi) and a third MCP token in Hermes' Secret.
- ADR-0029 still holds for `lab-actions`: every call there needs a click. This ADR adds a second, narrower, unattended path. It doesn't change the first.
- Revisit when Hermes gets a separate model for remediation decisions, or when a fault class proves safe enough to add (via a run review and a PR to this allow-list).

## In a team or enterprise setting
This is the standard auto-remediation shape: a decision maker (here an LLM agent, often a rules engine) proposes, and a policy engine with typed actions, preconditions, rate limits and a fail-closed circuit breaker disposes. Start every action in shadow mode, promote it per environment on evidence, and make correlated failures stop the automation and page a human instead of letting it "fix" the whole fleet at once.
