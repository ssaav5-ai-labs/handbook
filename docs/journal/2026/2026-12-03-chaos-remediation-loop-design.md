---
type: journal
title: Designing a self-improving remediation loop for the SRE agents
description: Why and how the lab's AI on-call gets unattended, guarded remediation and a scored chaos harness that runs three improvement cycles; ADR-0040 and ADR-0041 proposed, playbook 10 written.
domain: ai-stack
tags: [chaos-engineering, auto-remediation, circuit-breaker, evals, hermes, crewai, game-day]
status: active
created: 2026-12-03
updated: 2026-12-03
visibility: public
reuse: lab-specific
blog: candidate
---

# 2026-12-03: Designing a self-improving remediation loop

## Goal
Show, with numbers, that the lab's agents can detect, fix, verify and explain failures, and that they get better when their mistakes are fed back to them. Two of my ideas merged into one loop: a chaos harness that inventories the cluster, picks likely failures, injects them, scores the response and updates skills and memories over three cycles; and Hermes plus the crews growing from "advise" to "remediate, validate, explain".

## What I did
- Read where the agents stand: read-only crews, one click-gated write action (ADR-0029), no scored evaluations yet (open question since playbook 07).
- Proposed [ADR-0040](../../decisions/0040-guarded-auto-remediation-with-circuit-breaker.md): a second MCP server, `lab-remediate`, that Hermes may call without a click, with four reversible actions, preconditions, rate limits, a fail-closed circuit breaker, shadow mode and self-verification.
- Proposed [ADR-0041](../../decisions/0041-chaos-game-days-score-and-improve-agents.md): Chaos Mesh in a sacrificial `chaos-lab` namespace with an SLO and burn-rate alerts, a separate `chaos-runner` that knows the ground truth and scores, learnings as PRs, three cycles with a held-out fault.
- Wrote the [design](../../domains/ai-stack/design-chaos-remediation-loop.md) (fault catalog, scorecard) and [playbook 10](https://github.com/ssaav5-ai-labs/handbook/blob/main/playbooks/10-chaos-remediation-loop/PLAYBOOK.md).

## What broke and how I fixed it
Nothing ran yet.

## Decisions made (link ADRs)
- Policy in code, not in the prompt: the agent decides what, the policy engine decides whether (ADR-0040).
- The judge is separate from the judged, and learnings are reviewed PRs, not opaque agent memory (ADR-0041).
- Restraint is scored: some faults are correctly fixed by doing nothing.

## Next
- Build it through the ADR-0038 phase 2 path (Claude Code on the devbox delegating to `opencode run`), starting with steps 1 to 4.
- Game day: three cycles, then the report and a blog draft.

## Update: ADR-0038 phase 2 gate run (17:55)
- I set up the devbox `agent` user (how-to steps 1 to 5 and 9) from my own shell. Two snags: `ssh debian@<ip>` skips the `~/.ssh/homelab` key (use `ssh devbox`), and pasting a block that starts with `sudo -iu agent` swallows the rest of the paste.
- Claude, over Remote Control as `agent`, did steps 6 to 8 and every Verify check with nothing pasted by me: `gh`, `kubectl`, `jq` and OpenCode 1.19.3 in `~/.local/bin`, five clones in `~/work`, the delegation config (0 `ask` rules), read-only RBAC confirmed, no access to `/home/debian` or Docker, all 10 Argo CD apps Synced/Healthy, and a read-only `opencode run` answered through the gateway (`code` alias). Gate passed.
- Fixes: the delegation script now also allows `~/work/**` (the devbox's repo folder) as an external directory, and the how-to lists `jq` and the OpenCode install location.

## Update: step 1 headroom
Read-only measurement by Claude on the devbox (`kubectl top`, `describe node`, per-pod usage). One snapshot at about 17:58; the 7-day peaks are in Grafana Cloud and weren't queried.

| Node | Allocatable mem / CPU | Used (top) | Requests | Limits | CPU used |
| --- | --- | --- | --- | --- | --- |
| k3s-01 | 3268 Mi / 3500m | 2034 Mi (62%) | 710 Mi (21%) | 2250 Mi (68%) | 191m (5%) |
| k3s-02 | 3268 Mi / 3500m | 2237 Mi (68%) | 428 Mi (13%) | 1146 Mi (35%) | 254m (7%) |
| k3s-03 | 10815 Mi / 5500m | 5594 Mi (51%) | 4080 Mi (37%) | 9568 Mi (88%) | 122m (2%) |

Largest pods: k3s-01 `career/job-search` 336 Mi (limit 1 Gi), alloy-logs 136, alloy-operator 98; k3s-02 alloy-logs 146, argocd-server 43, traefik 38; k3s-03 litellm 877, hermes 700, argocd-application-controller 547, alloy-metrics 464, sre-crews 306. `k3s-03` also holds the two local-path PVs (`hermes/hermes-data`, `llm-gateway/data-postgres-0`).

Placement and the 15% check (by usage):

| Pod | Node | Mi |
| --- | --- | --- |
| podinfo ×2 | one each on k3s-01 and k3s-02 | ~40 each |
| loadgen | k3s-01 | ~20 |
| chaos-daemon | k3s-01, k3s-02 | ~80 each |
| chaos-controller-manager (1 replica) | k3s-03 | ~200 |
| lab-remediate | k3s-03 | 48 |
| chaos-runner Job (while running) | k3s-03 | ~200 |

| Node | Used before → after | Free after | ≥ 15%? |
| --- | --- | --- | --- |
| k3s-01 | 2034 → ~2174 Mi | ~1094 Mi (33%) | yes |
| k3s-02 | 2237 → ~2357 Mi | ~911 Mi (28%) | yes |
| k3s-03 | 5594 → ~6042 Mi | ~4773 Mi (44%) | yes |

- The playbook said `chaos-lab` on `k3s-03`; that can't work, because stress, network and container faults go through the chaos-daemon on the target's node and the daemon stays off `k3s-03`. Step 1's text is fixed.
- Limits on `k3s-03` go from 88% to about 96% of allocatable with the new pods. Limits are caps, not reservations.
- Chaos Mesh: current stable **v2.8.9** (2026-11-28). The chart's defaults need overrides (3 controller replicas at 256 Mi, dashboard and DNS server on, daemon runtime `docker`); listed in step 4.
- All three nodes run k3s's embedded containerd (`containerd://2.3.4-k3s1.36`) with no `--data-dir` or runtime-endpoint override in the node args, so the socket is k3s's default `/run/k3s/containerd/containerd.sock`.
- Cycle shape decided: F2, F3, F8 every cycle, F5 held out for cycle 3, B1 in cycle 3; Traefik is the platform target.

## Update: step 5 breaker state (deviation from ADR-0040)
- First start of `lab-remediate` (homelab-gitops #127): `"breaker": "open", "breaker_reason": "no-state"` as designed, but also `state-unreadable`, a 404 on the Lease `lab-remediate-breaker`. Argo CD excludes `coordination.k8s.io/Lease` by default (`ExcludedResourceWarning` on `sre-crews`), so the Lease was never created and the breaker could never close, even after a reset. Fail-closed, so nothing unsafe happened. The envtest admission test applied the files directly, so it couldn't catch an Argo CD exclusion.
- Fix (homelab-agents #48, homelab-gitops #131): the breaker state lives in the ConfigMap only. The Lease only recorded the last writer; the ConfigMap is replaced with its `resourceVersion`, so a concurrent write fails with 409 and the action is refused. ADR-0040 says "ConfigMap and Lease"; it stays as accepted, and this entry records the deviation.
- The server's JSON log lines were wrapped over many lines by the Rich handler FastMCP installs on the root logger; `lab-remediate` now has its own stdout handler, one JSON object per line.
- Step 5's Verify now gives the exact log command (the startup line is JSON, not `key=value`) and says a fresh install starts *open* (`no-state`) and stays open until the step 6 reset. My first Verify note in the thread wrongly said to expect `closed`.

## Update: step 5 Verify results
Run by Shawn with his admin kubeconfig as `system:serviceaccount:sre:lab-remediate`, after homelab-gitops #127 synced.

RBAC (`kubectl auth can-i --as=…`), 4 of 4 as expected:

| Check | Result |
| --- | --- |
| `delete pods -n chaos-lab` | yes |
| `delete pods -n hermes` | no |
| `get secrets -n sre` | no |
| `patch applications.argoproj.io/hermes -n argocd` | no |

Admission policies (`--dry-run=server`):

| Request | Result |
| --- | --- |
| `patch node k3s-01` `{"spec":{"unschedulable":true}}` | allowed: `node/k3s-01 patched` |
| `patch node k3s-03` `{"spec":{"unschedulable":true}}` | denied: `ValidatingAdmissionPolicy 'lab-remediate-node-guard' with binding 'lab-remediate-node-guard' denied request: lab-remediate may not change node k3s-03 (ADR-0040: never k3s-03)` |
| `patch node k3s-01` `{"metadata":{"labels":{"x":"1"}}}` | denied: `ValidatingAdmissionPolicy 'lab-remediate-node-guard' with binding 'lab-remediate-node-guard' denied request: lab-remediate may only change spec.unschedulable on a node, not its labels or annotations` |
| `patch application chaos-lab -n argocd` `{"spec":{"syncPolicy":{"automated":{"selfHeal":true}}}}` | denied: `ValidatingAdmissionPolicy 'lab-remediate-app-guard' with binding 'lab-remediate-app-guard' denied request: lab-remediate may only set .operation on an Application, not change its spec…` (message cut off in the paste) |

- The allowed cordon printed `patched` without kubectl's "(server dry run)" suffix. Checked afterwards: `k3s-01` has no `spec.unschedulable` and there are no node events, so nothing was cordoned.
- Not run yet: the allowed `.operation` sync dry run on `chaos-lab`, and the startup log line (waits for homelab-agents #48 and homelab-gitops #131, the Lease fix).

## Update: step 5 Verify, last check
- The allowed sync dry run as `lab-remediate`, `kubectl -n argocd patch application chaos-lab --type=merge -p '{"operation":{"sync":{"revision":"HEAD"}}}' --dry-run=server`, printed `application.argoproj.io/chaos-lab patched`. With the four results above, the admission-policy checks are complete: one allowed cordon, one allowed sync, three denials.

## Update: step 6 plan
- PRs: homelab-agents #49 (`reset_breaker` in lab-actions, skill `remediate` 0.1.0 + `fault-signatures.yaml`, `alert-triage` 0.3.0), homelab-gitops #132 (Hermes `lab_remediate` trusted, egress, `SOUL.md`, the lab-actions breaker Role).
- Held-out rule: the signatures describe symptoms, never catalog faults, and have nothing for partitions or latency; unmatched means *report, don't act*. A test enforces it.
- The playbook's drill (delete a pod by hand) couldn't trigger anything: the pod heals in seconds and `ChaosLabPodNotReady` has `for: 5m`. The drill is now a 10-minute PodChaos `pod-failure` as `chaos-runner`, with the order reset → drill → `policy=allow` + `shadow: not executed` → second ask → `policy=deny` (rate limit, which also opens the breaker) → reset again.

## Update: step 6, Hermes trust value (deviation from ADR-0040's wording)
- After homelab-gitops #132, Hermes logged `MCP trust: unrecognized trust value 'trusted' — treating as 'untrusted' (valid values: full, untrusted)`. ADR-0040 and the docs said `trust: trusted`; Hermes v0.22.7 has no such value, so `lab_remediate` was click-gated and alert-driven calls would have been denied. Fail-closed, nothing unsafe; it blocked the step 6 drill.
- Fix: homelab-gitops #133 sets `trust: full`. Read from the Hermes source at tag v0.22.7: the trust tier is used only by the per-call approval gate for write-capable tools, so `full` skips that prompt and nothing else; tool filtering (`tools.include`), spend limits and event-subscription approval don't depend on it. An omitted `trust` also means `full`.
- ADR-0040 keeps its wording ("`trust: trusted`"); its intent, no click with the server's policy as the guard, is what `full` does. The how-to, `reference-hermes.md` and playbook 10 step 6 now say `full`.
- Also seen: at 21:17 Hermes parked `crews`, `lab_actions` and `lab_remediate` after five failed connections while the sre-crews pods were rolling to the new image; no errors after the gateway restarted at 21:22.
