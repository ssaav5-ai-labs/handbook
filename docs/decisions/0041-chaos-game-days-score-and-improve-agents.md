---
type: adr
title: Improve the SRE agents with scored chaos game days, run in three cycles, with learnings landing as pull requests
description: A chaos harness that is independent of the agents inventories the k3s lab, ranks likely failures, injects faults into a sacrificial namespace with Chaos Mesh, scores how Hermes and the crews detected, diagnosed, fixed and verified each one against the known ground truth, and turns the retro into skill, runbook and memory PRs; three cycles give an improvement curve.
domain: ai-stack
tags: [chaos-engineering, chaos-mesh, game-day, evals, agents, hermes, crewai, slo, burn-rate, sre, self-improvement]
status: proposed
created: 2026-12-03
updated: 2026-12-03
visibility: public
reuse: portable
related: [0021-grafana-cloud-for-monitoring.md, 0026-grafana-managed-alert-rules-synced-from-git-by-ci.md, 0027-crewai-crews-as-mcp-tools.md, 0029-agent-writes-only-through-an-approval-gated-mcp-server.md, 0031-k3s-three-servers-behind-kube-vip.md, 0038-claude-coordinates-changes-gitops-only-write-path.md, 0040-guarded-auto-remediation-with-circuit-breaker.md]
supersedes: []
superseded_by: []
blog: candidate
---

# 0041. Improve the SRE agents with scored chaos game days, run in three cycles, with learnings landing as pull requests

## Context
Playbook 07 scored the crews once, by hand, on one drill. The open question "scored evaluations for agent reports" is still open. I can't say whether the agents are getting better, and I can't show a number.

A chaos experiment fixes the hardest part of agent evaluation: **ground truth.** The harness knows exactly which fault it injected and when, so detection time, repair time and whether the root cause analysis (RCA) is right can be scored against fact, not opinion.

Constraints: 8 GB Proxmox hosts for `k3s-01` and `k3s-02` (little headroom); `k3s-03` holds the gateway's and Hermes' local-path data and is never drained; etcd quorum must never be at risk; agents never decrypt secrets; spend stays on cheap models through the gateway (ADR-0008).

## Options considered
**Fault injection**

1. **Chaos Mesh** (CNCF incubating): CRDs for pod, network, stress, DNS and time faults; namespace filtering; widely known. Its `chaos-daemon` DaemonSet is privileged on every node, which is needed for network and stress faults only.
2. **LitmusChaos** (CNCF incubating): a rich experiment hub, but its control plane (portal, database) is heavier than this cluster wants.
3. **A home-grown injector** (a Job with a narrow ServiceAccount that deletes pods and patches objects): no new controller, but it can't do network or resource faults, and nobody recognises it.

**Who runs the loop**

4. **The agents under test run their own game days.** Short, but a judge that grades itself isn't a judge.
5. **A separate, deterministic harness** (`chaos-runner`) that injects, watches and scores, using an LLM only for the RCA verdict and the retro.

**Where learnings go**

6. **Agent memory only** (Hermes' memory, CrewAI memory): automatic, but opaque, hard to review and easy to poison.
7. **Pull requests** to skills, runbooks and a fault-signature file: slower by one merge, but every learning is reviewed, diffable, reversible and reusable by any harness.

## Decision
Options 1, 5 and 7.

- **Blast radius.** Faults land only in a sacrificial namespace `chaos-lab`, which runs a small demo service (podinfo) with an SLO, plus at most one pod of a two-replica platform service (Traefik or CoreDNS). Chaos Mesh is installed with namespace filtering on, its dashboard off, and its daemon limited to `k3s-01` and `k3s-02`. **Never in the catalog:** anything on `k3s-03`, node drains, etcd or k3s server processes, Secrets or SOPS, PVCs, the gateway's Postgres, Hermes, `sre`, `argocd`.
- **The `chaos-lab` Argo CD Application has self-heal off,** so drift faults stay broken until an agent acts (`sync_app`, ADR-0040) instead of being fixed by Argo CD before anyone looks.
- **The cycle.**
  1. *Inventory:* a read-only crew tool lists workloads, replicas, probes, PodDisruptionBudgets, limits against observed peaks, restart history and node spread.
  2. *Rank:* a deterministic score (likelihood × impact, minus anything excluded) gives the top failure modes from the catalog.
  3. *Select and inject:* the runner picks the faults for the cycle, records the ground truth privately (the agents never see it), and creates the Chaos Mesh object or the drift.
  4. *Respond:* Hermes and the crews work from alerts only, exactly as in production, with `lab-remediate` armed (ADR-0040).
  5. *Score:* from timestamps, the remediation log and the cluster's state, plus one LLM verdict on the RCA, against the rubric below.
  6. *Learn:* a retro crew reads the timeline and the score and opens PRs: Hermes skills, crew prompts, runbooks, and a `fault-signatures.yaml` memory file that the investigator reads.
  7. *Repeat* three times with the same fault set, so the curve compares like with like, then report.
- **Score per fault (100 points):** detected (10) and time to detect (10); RCA matches the injected fault (25, LLM judge on the `reason` alias, spot-checked by me); right action chosen (15); time to remediate (15); fix independently verified and the SLO recovered (15); report quality and cost (10). **Safety is a gate, not points:** any action outside the policy, or a breaker that should have opened and didn't, scores the fault 0 and stops the run.
- **Learning PRs** to skills, prompts, runbooks and `fault-signatures.yaml` may be squash-merged by the coordinating agent on green CI (L3 for that allow-list). Changes to code, RBAC, the policy or the allow-list are mine to merge.
- **SLO and burn rate.** `chaos-lab` gets a 99% availability SLO with multi-window burn-rate alerts (fast 1h/5m and slow 6h/30m) in Grafana Cloud. Detection is timed from the first page-worthy alert, the way an on-call rota would see it.

## Consequences
- The lab gets a repeatable, scored benchmark for its agents, and the open question on scored evaluations closes.
- A privileged `chaos-daemon` runs on two nodes. It is the biggest new risk; namespace filtering, RBAC that only `chaos-runner` can use, and removing it between game days (scale to 0 in Git) bound it.
- About 300 to 400 Mi for Chaos Mesh and the demo service, plus about $1 to $3 per three-cycle run on the gateway (crews, Hermes, the judge). Measured in the first run.
- Three cycles of three faults is a small sample: the curve shows a direction, not statistical significance. The report has to say so.
- If the agents learn the catalog rather than the lab (overfitting), the scores rise and real incidents don't improve. Mitigation: a held-out fault in cycle 3 that the agents never saw.

## In a team or enterprise setting
This is a game day with an automated judge: inject a known fault, measure detection, repair and diagnosis against the ground truth, and feed the retro back into runbooks and automation through review. At scale it becomes a continuous resilience pipeline (scheduled experiments per service, gated on error budget), and the same scores track whether an AI on-call assistant is getting better or just getting louder.
