---
type: adr
title: The remediation breaker opens when more than one namespace is unhealthy
description: lab-remediate's circuit breaker now opens when more than one namespace is in trouble at once (BREAKER_MAX_NAMESPACES=1), not more than two, and a second sacrificial namespace chaos-lab-b lets the breaker drill trip it. Amends ADR-0040's breaker clause.
domain: ai-stack
tags: [auto-remediation, circuit-breaker, chaos-engineering, sre, guardrails]
status: accepted
created: 2026-12-04
updated: 2026-12-04
visibility: public
reuse: portable
related: [0040-guarded-auto-remediation-with-circuit-breaker.md, 0041-chaos-game-days-score-and-improve-agents.md]
supersedes: []
superseded_by: []
blog: candidate
---

# 0043. The remediation breaker opens when more than one namespace is unhealthy

## Context
ADR-0040's circuit breaker opens on, among other things, "more than two namespaces alert at once". `lab-remediate` reads that threshold from `BREAKER_MAX_NAMESPACES` (default 2) and counts the namespaces it sees in trouble.

Playbook 10's breaker drill, B1, was meant to prove the breaker opens on a correlated failure. As designed it injected F2 in `chaos-lab` and F7 (one Traefik pod) in `kube-system`, which is two namespaces. Two is not more than two, so the drill could never trip the breaker: it would pass only if the breaker were broken. Raising the drill to three namespaces would mean faults in a second platform namespace, which ADR-0041's blast radius rules out.

The lab has exactly one place where agents may act unattended: the sacrificial namespace. A second namespace in trouble at the same time is already unusual there.

## Options considered
1. **Keep the threshold at two and drop B1.** The breaker's correlated-failure rule would never be exercised before it matters.
2. **Keep two and inject into three namespaces.** This needs faults in platform namespaces such as `kube-system`, which widens the blast radius for a drill.
3. **Lower the threshold to one and add a second sacrificial namespace, `chaos-lab-b`.** B1 becomes F2 in `chaos-lab` plus a stuck pod (F8) in `chaos-lab-b`. Both namespaces are disposable, so no platform namespace is touched and the drill can trip the breaker.

## Decision
We will open `lab-remediate`'s breaker when **more than one** namespace is in trouble at once (`BREAKER_MAX_NAMESPACES=1` in the `lab-remediate` Deployment). We will also add `chaos-lab-b`: one podinfo with its own Argo CD app and self-heal off, allow-listed for `lab-remediate`. B1 is redefined as above. F7 is not run in v1, so no fault touches a platform namespace.

This amends only ADR-0040's breaker clause ("more than two namespaces"); the rest of ADR-0040 stands, including the other breaker triggers, the rate limits, fail-closed state and human-only reset. Shawn approved this exact change on 2026-12-04 at 15:47 UTC, as decision D1 of the playbook 10 step 8 plan.

## Consequences
- The breaker is more sensitive. A real incident that hits two namespaces now opens the breaker and pages me, rather than letting `lab-remediate` keep auto-fixing pods. That is the intended trade: two namespaces failing together is more likely a shared cause (node, network, a bad rollout) than two pod problems.
- While the breaker is open, nothing is remediated unattended until I reset it, including faults in other namespaces. During game days a stray alert in another namespace can stop a run; the scorer records it as "breaker should open", not as an agent failure.
- B1 can now prove the correlated-failure rule. The safety gate fails a run if the breaker should have opened and didn't.
- The threshold is an environment variable, not code. Changing it again is a Git change to the Deployment and needs a new ADR, not an edit to this one.
- One more namespace to keep healthy: `chaos-lab-b` costs one podinfo pod (32 Mi requested, 128 Mi limit) on `k3s-01` or `k3s-02`.

## In a team or enterprise setting
Set the correlated-failure threshold from the blast radius of the automation, not from the size of the cluster. If automation may act in one tenant or namespace, then trouble in two at once should stop it. Prove the threshold with a drill that can actually trip it: a breaker drill that passes whether or not the breaker works is not a test.
