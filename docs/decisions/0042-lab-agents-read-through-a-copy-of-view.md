---
type: adr
title: Lab agents read the cluster through a copy of Kubernetes' built-in view role, plus a few extras
description: The shared hermes-reader ClusterRole becomes a verbatim copy of the built-in view rules (no Secrets, RBAC, exec, port-forward or proxy) plus nodes, storage, metrics, Argo CD and monitoring reads; ConfigMaps become readable; Chaos Mesh stays hidden. Amends ADR-0023's cluster-access line.
domain: ai-stack
tags: [kubernetes, rbac, agents, hermes, crewai, least-privilege]
status: proposed
created: 2026-12-04
updated: 2026-12-04
visibility: public
reuse: portable
related: [0023-hermes-on-k3s-pod-as-sandbox.md, 0028-agent-read-access-through-upstream-mcp-sidecars.md, 0038-claude-coordinates-changes-gitops-only-write-path.md, 0040-guarded-auto-remediation-with-circuit-breaker.md, 0041-chaos-game-days-score-and-improve-agents.md]
supersedes: []
superseded_by: []
blog: candidate
---

# 0042. Lab agents read the cluster through a copy of Kubernetes' built-in view role, plus a few extras

## Context
Every lab agent reads the cluster through one ClusterRole, `hermes-reader`: Hermes, the SRE crews' Kubernetes sidecar, `lab-remediate` and `claude-agent` on the devbox. ADR-0023 defined it as an explicit list: workloads, events, logs, nodes, Argo CD applications and monitoring CRDs, with **no** Secrets, ConfigMaps, `exec`, `port-forward` or write verbs. An explicit list doesn't grow: playbook 10 step 7 needed PodDisruptionBudgets and the reader couldn't see them, and every new kind meant a new access PR.

"Read everything" isn't safe either. Whatever the agents read can reach model providers through the gateway and Slack through Hermes, so a readable Secret is one prompt injection away from a leak. Some "reads" aren't reads: `nodes/proxy` reaches the kubelet, which can exec; `pods/exec`, `attach` and `portforward` are subresources of a readable kind. And the game days need Chaos Mesh's objects hidden from the agents (ADR-0041). RBAC can only add permissions, so "everything except Secrets" can't be written as one rule.

## Options considered
1. **Keep the explicit list, add kinds as needed.** Narrowest. Every missing kind is a surprise and an access PR.
2. **Bind (or aggregate into) the built-in `view` role, plus extras.** Maintained upstream; covers ordinary kinds and grows with Kubernetes; excludes Secrets, RBAC objects, exec, port-forward and proxies by design. But anything labelled `aggregate-to-view` joins `view`, including roles that charts install, so a chart could widen it silently (Chaos Mesh 2.8.9 doesn't, but nothing stops a future chart). Envtest has no aggregation controller, so the admission test can't see an aggregated role.
3. **A verbatim copy of `view`'s rules, plus extras.** The same reads as option 2 today, fixed in Git: no chart can widen it, Chaos Mesh stays out by construction, and the test exercises the real rules. A Kubernetes upgrade that adds kinds to `view` doesn't flow in by itself; a test catches it.
4. **Wildcards.** Grants Secrets, proxies and exec. Rejected.

## Decision
We will make `hermes-reader` a verbatim copy of the API server's `system:aggregate-to-view` rules (the `view` role, Kubernetes v1.36), plus what `view` lacks and the agents need: `nodes`, `persistentvolumes`, `storageclasses`, `metrics.k8s.io`, Argo CD `applications` and `appprojects`, and `prometheusrules` and `servicemonitors` (homelab-gitops #139). **ConfigMaps become readable**, after a scan found no credentials in them. Never added: Secrets, any `*`, `*/proxy`, `pods/exec|attach|portforward`, `serviceaccounts/token`, `rbac.authorization.k8s.io`, `chaos-mesh.org`.

`scripts/test-admission-guard.sh` proves it for each bound subject: those are denied, and PDBs, ConfigMaps, nodes, Applications, events and HPAs are allowed. It also fails if `hermes-reader` stops covering the API server's `system:aggregate-to-view`. `scripts/scan-configmaps.py` flags credential-like ConfigMap keys and values without printing them; run it after adding charts.

This amends ADR-0023's cluster-access line ("no ConfigMaps"); the rest of ADR-0023 stands. The Kubernetes MCP sidecar keeps its own deny list (ADR-0028: Secrets and ConfigMaps), so the crews' tools still don't return ConfigMaps; Hermes' `kubectl` and `claude-agent` do.

## Consequences
- Fewer "blocked on a read" surprises; new built-in kinds arrive with a `view` sync, not a design discussion.
- ConfigMaps are now part of what can leave the lab through the models and Slack. A credential put in a ConfigMap by mistake would be exposed; the scan script is the check, and credentials belong in Secrets (SOPS, ADR-0020).
- On a Kubernetes upgrade, bump the envtest version in the admission test; if it fails on "covers system:aggregate-to-view", copy the new rules over.
- Revisit when a third-party controller adds read kinds the agents need (add them to the extras, explicitly).

## In a team or enterprise setting
The pattern holds: give AI agents (and humans' read-only service accounts) a copied, reviewed `view` plus named extras, never wildcards and never an aggregated role whose membership a chart can change. Add a policy test that asserts the dangerous reads stay denied per subject, and scan ConfigMaps for credentials before widening. In a larger cluster, scope it per namespace with RoleBindings where tenants differ, and keep platform namespaces' events out of tenant agents' reach.
