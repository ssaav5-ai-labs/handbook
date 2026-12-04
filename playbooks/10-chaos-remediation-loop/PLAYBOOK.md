---
type: playbook
title: A self-improving remediation loop - chaos game days that score the SRE agents and feed their learnings back
description: Builds guarded unattended remediation for Hermes (lab-remediate, with rate limits and a circuit breaker), a sacrificial chaos-lab namespace with an SLO, Chaos Mesh, and a chaos-runner that inventories the lab, injects ranked faults, scores the agents against the ground truth and opens learning PRs; then runs three scored cycles and reports the improvement curve.
domain: ai-stack
tags: [chaos-engineering, chaos-mesh, auto-remediation, circuit-breaker, slo, burn-rate, evals, hermes, crewai, mcp, game-day]
status: draft
created: 2026-12-03
updated: 2026-12-04
visibility: public
reuse: portable
repo: homelab-agents
depends_on: [../07-sre-crews, ../06-hermes, ../02c-devbox]
related:
  - ../../docs/decisions/0029-agent-writes-only-through-an-approval-gated-mcp-server.md
  - ../../docs/decisions/0038-claude-coordinates-changes-gitops-only-write-path.md
  - ../../docs/decisions/0040-guarded-auto-remediation-with-circuit-breaker.md
  - ../../docs/decisions/0041-chaos-game-days-score-and-improve-agents.md
  - ../../docs/domains/ai-stack/design-chaos-remediation-loop.md
  - ../../docs/domains/ai-stack/reference-sre-crews.md
  - ../../docs/domains/ai-stack/howto-add-agent-action.md
  - ../../docs/domains/workstation/howto-devbox-agent-user.md
blog: candidate
---

# A self-improving remediation loop

## What you'll have at the end
A loop that tests the lab's own AI on-call and makes it better, with numbers. The design is in [design-chaos-remediation-loop](../../docs/domains/ai-stack/design-chaos-remediation-loop.md).

- **The system under test:** Hermes and the crews, now able to fix a few routine faults on their own through `lab-remediate`, inside rate limits and a fail-closed circuit breaker ([ADR-0040](../../docs/decisions/0040-guarded-auto-remediation-with-circuit-breaker.md)).
- **The harness:** `chaos-runner` inventories the cluster, ranks the likely failures, injects them into a sacrificial `chaos-lab` namespace with Chaos Mesh, scores detection, diagnosis, repair and verification against what it really broke, and opens PRs with the lessons ([ADR-0041](../../docs/decisions/0041-chaos-game-days-score-and-improve-agents.md)).
- **The result:** three cycles, a score per fault per cycle, an improvement curve, and a write-up a hiring manager can read.

## How this playbook is run
This is the first playbook built through the ADR-0038 phase 2 path. A Claude project thread coordinates. Claude Code runs on the devbox as the `agent` user (Remote Control) and delegates bulk coding to `opencode run` with the delegation config (every *ask* becomes *deny*). Every change lands as a PR. You approve merges that change code, RBAC or policy, answer the 🧑 steps, and hold the secrets. The agent never runs `sops`, never reads a Secret's data, and never writes to the cluster outside Git, except through the tools this playbook builds.

## Before you start 🧑
- [ ] The devbox `agent` user is set up and `claude remote-control` is running in its tmux session ([howto-devbox-agent-user](../../docs/domains/workstation/howto-devbox-agent-user.md), step 9).
- [ ] Playbook 07 is done: `sre-crews` and `lab-actions` are healthy (`kubectl -n sre get deploy`).
- [ ] A free afternoon for the game day (step 10). The build steps fit in evenings.

## Kick it off
From the Claude project thread (or from the devbox `agent` user's Claude Code):

> Run the playbook `playbooks/10-chaos-remediation-loop`. Delegate coding to `opencode run` on the devbox and open PRs; I approve merges.

## Steps

### 1. Measure the headroom
**Why:** Chaos Mesh, the demo service and two small servers need about 400 to 500 Mi, and `k3s-01` and `k3s-02` are tight.
**Actions:** Read-only: `kubectl top nodes`, requests against allocatable per node, the last 7 days' peaks (the weekly capacity report's numbers). Propose where each new pod goes: Chaos Mesh's controller, `lab-remediate` and the `chaos-runner` Job on `k3s-03` (they only talk to the API); the `chaos-lab` pods and the daemon on `k3s-01` and `k3s-02` only. `chaos-lab` can't go on `k3s-03`: StressChaos, NetworkChaos and `container-kill` act through the chaos-daemon on the target pod's node, the daemon stays off `k3s-03`, and the catalog never targets `k3s-03` (it holds the local-path data of Hermes and Postgres).
**Verify:** A table with free memory per node after the planned additions, each at least 15% of allocatable.
**Record:** Journal.
**Result (2026-12-03):** all three nodes stay above 15% free (k3s-01 ~33%, k3s-02 ~28%, k3s-03 ~44% by usage); the tables are in the [journal](../../docs/journal/2026/2026-12-03-chaos-remediation-loop-design.md#update-step-1-headroom).

### 2. The fault catalog and its exclusions
**Why:** The catalog is the blast radius, written down before anything can break.
**Questions:**
- Cycle shape. Default **the same three faults every cycle, plus one held-out fault in cycle 3** (comparable curve, checks for overfitting).
- Which platform service may take a single-pod fault. Default **Traefik** (two replicas). Not CoreDNS on the first run.

**Decided (2026-12-03):** F2 (crash loop from config drift), F3 (OOM) and F8 (stuck pod) every cycle; F5 (network partition) held out for cycle 3; the breaker drill B1 in cycle 3. The single-pod platform target is Traefik.
**Changed (2026-12-04, step 8):** F7 is not run in v1; B1 is F2 in `chaos-lab` plus F8 in a second sacrificial namespace, `chaos-lab-b`, with the breaker opening on more than one namespace in trouble (design page, "Fault catalog").

**Actions:** `homelab-agents/chaos/catalog.yaml`: each fault with its id, Chaos Mesh kind or drift recipe, target, expected signal, expected fix, and the expected *allowed* action (or "PR" or "page"). Start from the design page's table. A test fails the build if any entry targets an excluded namespace or node, or has no expected signal.
**Verify:** CI green; `catalog.yaml` has no `k3s-03`, `kube-system` (except the single named pod fault), `hermes`, `sre`, `argocd`, `career` or `llm-gateway` targets.
**Record:** Design page: the final catalog.

### 3. The sacrificial namespace and its SLO
**Why:** Faults need a target that matters enough to alert on and nothing depends on.
**Actions:** `homelab-gitops`:
- `platform/chaos-lab/`: namespace (PSS `restricted`), podinfo with 2 replicas, probes and a PDB (`minAvailable: 1`), a small load generator (one request per second) so the SLO has traffic, NetworkPolicy default-deny plus what podinfo needs.
- `apps/chaos-lab.yaml`: automated sync with prune but **`selfHeal: false`** (ADR-0041), and the finalizer.
- `platform/monitoring/rules.yaml`, group `chaos-lab`: availability SLI from Traefik or podinfo request metrics, SLO 99%, burn-rate alerts `ChaosLabBurnFast` (1h and 5m windows, 14.4×, critical) and `ChaosLabBurnSlow` (6h and 30m, 6×, warning), plus `ChaosLabPodNotReady` (5m). Check the series count stays under the free tier's budget.

**Verify:** `chaos-lab` `Synced/Healthy`; the rules are `Normal` in Grafana Cloud; a manual `kubectl -n chaos-lab scale deploy/podinfo --replicas=0` (🧑, then sync back) fires `ChaosLabPodNotReady`, and Hermes' poller picks it up.
**Record:** `docs/domains/platform/reference-monitoring.md`: the SLO and burn-rate rules.

### 4. Chaos Mesh, filtered and pinned
**Why:** A recognised tool with namespace filtering, so faults can't leak.
**Actions:** Look up the current Chaos Mesh release on its releases page and pin the chart and images by digest. Chart defaults to override (checked at v2.8.9): `controllerManager.replicaCount` is 3 at 256Mi each (use 1 replica, `128Mi` request, `256Mi` limit); `chaosDaemon.resources` is empty (use `64Mi`/`128Mi`); `dashboard.create` and `dnsServer.create` are `true` (set both `false`; no catalog fault uses DNSChaos); `chaosDaemon.runtime` is `docker` (k3s needs `containerd` with `socketPath: /run/k3s/containerd/containerd.sock`); `enableFilterNamespace` is `false`. `homelab-gitops/platform/chaos-mesh/`: `controllerManager.enableFilterNamespace: true` (only namespaces annotated `chaos-mesh.org/inject=enabled`, which is `chaos-lab` and, for the one Traefik fault, a pod-level selector), dashboard off, `chaosDaemon` with a nodeSelector for `k3s-01` and `k3s-02` only, resources from step 1. AppProject: Chaos Mesh CRDs allowed. A `chaos-runner` ServiceAccount that may create and delete Chaos Mesh objects in `chaos-lab` only.
**Verify:** A test PodChaos (`pod-kill`, one podinfo pod) as `chaos-runner` works in `chaos-lab`; the same object in `default` is refused by RBAC and ignored by the filter. `kubectl auth can-i --as=system:serviceaccount:chaos:chaos-runner create podchaos -n llm-gateway` is `no`.
**Record:** `docs/domains/platform/reference-chaos-mesh.md` (new): version, filter, how to turn it off (daemon to 0 replicas in Git).

### 5. `lab-remediate`, in shadow mode 🧑
**Why:** The policy engine from ADR-0040. It starts in shadow mode, so it decides but doesn't act.
**Actions:** `homelab-agents`, `crews/src/sre_crews/lab_remediate.py` (same image, own entry point): the four actions, preconditions, rate limits, the breaker with state in a ConfigMap, written with its `resourceVersion` so concurrent writers get a 409 instead of a lost update (starts *open* if the state is missing; no Lease, because Argo CD excludes Leases by default), `REMEDIATION_MODE=off|shadow|armed`, verification after each action, one JSON log line per call. Unit tests for every precondition, each breaker trigger, fail-closed start, `k3s-03` refusal and namespace refusal. `homelab-gitops/platform/sre-crews/`: ServiceAccount, Roles (as ADR-0040), Deployment (`10m`/`48Mi`, limit `128Mi`), Service, NetworkPolicy (ingress from Hermes only), the empty state ConfigMap.
🧑 `openssl rand -hex 32` → "homelab lab-remediate token" in the password manager; `sops edit` the new `lab-remediate-secret.enc.yaml` and Hermes' `secret.enc.yaml`. Say "done".
**Verify:** RBAC: `delete pods -n chaos-lab` yes; `-n hermes` no; `patch nodes` yes; `get secrets` no. `kubectl -n sre logs deploy/lab-remediate | grep '"event": "startup"'` shows one JSON line with `"mode": "shadow"` and `"breaker": "open"`, `"breaker_reason": "no-state"`: a fresh install starts open and stays open until the step 6 reset closes it. No `state-unreadable` lines (that would mean the server can't read its ConfigMap).
**Record:** `howto-add-agent-action.md`: the unattended path and its rules. `reference-sre-crews.md`: the server.

### 6. Hermes may call it, and knows when
**Why:** Without a click, the prompt is no guard. The skill says when to act, and the policy says what's allowed.
**Actions:** Hermes' managed config: `lab_remediate` with `trust: full` (Hermes' only no-click tier; `trusted` isn't a valid value and falls back to `untrusted`), tools `delete_pod`, `restart_workload`, `sync_app`, `cordon_node`, `uncordon_node`, `breaker_status`; `reset_breaker` goes in `lab_actions` (click-gated). `SOUL.md`: remediate only after a diagnosis with at least medium confidence, never retry a refused action by another route, always report action, evidence and verification. Skill `remediate` 0.1.0 in `homelab-agents/hermes-skills/`: read the crew's report, map it to an action through `fault-signatures.yaml` (generic symptoms, no chaos fault IDs, nothing for network partitions or latency: see the held-out rule in the design page), call it, read the verification, write the incident report (detect time, action, verified, RCA, confidence). `alert-triage` hands off to it after the crew report. `reset_breaker` and its Role (`get`/`update` on `configmaps/lab-remediate-state` only) for `lab-actions`; Hermes egress to `lab-remediate`.
**Verify:** A shadow-mode drill, in this order:
1. 🧑 In Slack: ask Hermes to reset lab-remediate's breaker (one Allow once). `breaker_status` shows `closed`.
2. Make one podinfo pod stuck unready, as `chaos-runner`. podinfo can switch its own readiness off, so the container stays Running and the app stays Synced (the `stuck-unready-pod` shape). Don't use PodChaos `pod-failure`: it swaps in the pause image, podinfo's `command` doesn't exist there, and the pod crash-loops instead (no signature, so no action), with the fault visible in its events. A hand-deleted pod heals in seconds, and `ChaosLabPodNotReady` needs 5 minutes before it fires.
   ```
   R=--as=system:serviceaccount:chaos:chaos-runner
   POD=$(kubectl -n chaos-lab get pods -l app.kubernetes.io/name=podinfo -o name | head -1)
   kubectl $R -n chaos-lab port-forward "$POD" 19898:9898 >/dev/null & sleep 3
   curl -X POST localhost:19898/readyz/disable; kill %1
   ```
3. The alert fires (about 5 minutes later), the crew diagnoses in `chaos-lab`, and Hermes' incident report names signature `stuck-unready-pod` and `delete_pod`. `kubectl -n sre logs deploy/lab-remediate | grep '"action": "delete_pod"'` shows `"policy": "allow"`, `"policy_reason": "shadow: not executed"`.
4. Turn readiness back on (same port-forward, `curl -X POST localhost:19898/readyz/enable`) and check both pods are Ready. In shadow mode nothing deleted the pod, so it stays unready until you do.

The rate-limit check (a second ask within 15 minutes is denied and opens the breaker) runs in step 9, with the runner.
**Record:** `reference-hermes.md`: the new server and skill. Journal: the drill's timings and log lines.

### 7. Inventory and ranking
**Why:** The loop starts from what this cluster really looks like, not from a generic list.
**Actions:** Crews server: read-only tool `inventory_lab` (deterministic, like the capacity report). For each workload it reports replicas, probes, PDB, limit against 7-day peak, restarts in 7 days and node spread, then ranks catalog faults by likelihood × impact, with exclusions applied in code. Output is JSON plus a short table.
**Verify:** Unit tests on recorded cluster data: the top 5 include at least one fault whose reason cites a real finding (for example a single-replica workload, restarts, or a limit close to its peak), and excluded targets never appear. After the image rolls out: the crews pod runs the new digest, and Hermes' `crews` MCP connection is healthy again after the rollout's parking window (`revived` in the Hermes log). The live `inventory_lab` call (the real top 5 with Grafana and PDB data) runs as part of step 9's dry run, where the runner calls it anyway.
**Record:** Design page: the ranking rule.

### 8. `chaos-runner` and the scorer 🧑
**Why:** An independent judge. It knows the truth; the agents don't.
**Actions:** the runner in `homelab-agents`: `inventory → select → inject → watch → score → retro`. It lives in the crews package (`crews/src/sre_crews/`, entry point `python -m sre_crews.chaos_runner`), in the sre-crews image like `lab-remediate`, not in `chaos/runner/` as first planned: the image builds from `crews/`, and the runner reuses the catalog copy, the MCP client and the redactor. `chaos/catalog.yaml` stays the source of the catalog.
- *Preflight*: Hermes has the `lab_remediate` MCP server connected (Hermes parks a server after five failed reconnects, for example during an sre-crews rollout, and re-probes only every 5 minutes), the breaker is closed, and the target is `Healthy`. Otherwise it doesn't inject.
- *Select* ranks with `inventory_lab`, but ignores restarts that fall inside the runner's own past fault windows (it knows them from its log), so a fault doesn't rank itself up next cycle.
- *Inject* writes the ground truth (fault id, start time, target) to its own log only, using injections that leave no fingerprint the agents can read (see "Keeping the ground truth hidden" in the design page).
- *Watch* polls for the first Grafana alert (detect time), `lab-remediate`'s log (action and time), and the target's recovery (pods Ready, SLO burn back to zero, app `Synced/Healthy`). Timeout 20 minutes, then it cleans up the fault itself.
- *Score* applies the rubric in the design page. Timings and safety come from data; the RCA verdict comes from the `reason` alias with the injected fault and Hermes' report side by side. It also writes each fault's episode as one JSONL training record (format in the design page, "Episode records"): what the agents saw, what they chose, the policy decision and the score, with the hidden truth in its own field and no secrets. The Job's own files don't survive it, so the records are committed to the private repo `homelab-chaos-records` through the runner's GitHub App. They never go to stdout (Loki, which the agents can query), into the cluster, or to homelab-agents (public). Its past fault windows, times only, are read back from its own log lines in Loki (homelab-agents #61).
- *Retro* is one crew run that reads the timeline and score and proposes changes to skills, prompts, runbooks and `fault-signatures.yaml`. The runner opens them as one PR per cycle through a GitHub App that may only open PRs in `homelab-agents`.
- The results go to the pod log as JSON. With D4 the Slack token is read-only (`channels:history`), so no scorecard is posted to Slack; that would be a separate decision.

🧑 Four secrets, through `sops` (exact steps in the homelab-gitops PR): a gateway virtual key `chaos` (budget $5 per 30 days), the GitHub App's private key (pull requests in `homelab-agents` only), a Grafana read token (Viewer), and a Slack token with `channels:history` for `#homelab-alerts` (Hermes' reports are read from there). `homelab-gitops/platform/chaos/`: the runner's ServiceAccount (the read-only `hermes-reader` cluster role; in `chaos-lab` and `chaos-lab-b` only: patch Deployments, delete pods, Chaos Mesh objects; `pods/log` in `sre` for `lab-remediate`'s log), a **suspended** CronJob `chaos-runner` (started with `kubectl create job --from`), NetworkPolicy. `chaos-lab-b`: namespace, one podinfo, its Argo CD app (self-heal off), and `lab-remediate` with `BREAKER_MAX_NAMESPACES=1` and `chaos-lab-b` allowed.
**Decided (2026-12-04, D1–D5):** breaker threshold 1 plus `chaos-lab-b` (D1); F7 out of v1 (D2); the runner's writes limited to the two lab namespaces (D3); the four secrets above (D4); the runner in the crews package (D5).
**Verify:** Unit tests for the scorer on recorded timelines (a perfect run scores 100; an out-of-policy action scores 0 and stops; a missed detection scores 0 for detection and time). CI green; the CronJob exists and is suspended.
**Record:** Design page: the scorecard format.

### 9. Dry run: one fault, shadow mode
**Why:** Prove the plumbing before scores count.
**Actions:** Follow [runbook-chaos-dry-run](../../docs/domains/ai-stack/runbook-chaos-dry-run.md), which has the commands and expected output.
- Check the preconditions: the runner Secret, the image, the breaker closed in shadow mode, no unready pod anywhere, the lab apps healthy, and Hermes not parked on `lab_remediate`.
- 🧑 Start one Job for F8 in cycle 0. `create job --from` can't take args, so they go in with `jq`:
  ```
  kubectl -n chaos create job dry-$(date +%Y%m%d-%H%M) --from=cronjob/chaos-runner --dry-run=client -o json \
  | jq '.spec.template.spec.containers[0].args = ["--live","--faults","F8","--cycle","0"]' | kubectl create -f -
  ```
  F8 (stuck pod), because F1 isn't one of the v1 faults. `lab-remediate` stays in shadow mode.

**Changed (2026-12-04, step 8):** the first version of this step read `create job dry-1 --from=cronjob/chaos-runner -- --faults F1 --cycle 0`. That command can't work (`--from` takes no args), and F1 isn't run in v1.

**Verify:**
- The scorecard arrives in the pod log, with parts and total; expect about 75 to 81 in shadow mode. The runbook explains each part.
- The ground truth, detect time and shadow action are right.
- The fault was cleaned up, and `chaos-lab` is `Healthy`.
- No other namespace was touched: check `kubectl get events -A` for the window.

`--faults` skips the runner's ranking, so step 7's live `inventory_lab` check moves to step 10's first cycle, which ranks.

Then the breaker check (moved from step 6). 🧑 Ask Hermes in Slack to remediate the same pod again. Do it after the shadow action but **before the runner's cleanup at 20 minutes**: once the pod is Ready again, `lab-remediate` refuses on its precondition before it looks at the rate limit. Expected:
- `lab-remediate` logs `"policy": "deny"` with a rate-limit reason;
- a rate-limit hit **opens the breaker** (by design), so `breaker_status` shows `open`.

🧑 Reset it (Allow once) before step 10.

**Record:** Journal: the dry-run scorecard and anything fixed.

### 10. Game day: three cycles 🧑
**Why:** The point of it all, a curve.
**Actions:**
- 🧑 Before cycle 1:
  - create the private repo `homelab-chaos-records` (with a README) and add it to the runner's GitHub App installation;
  - send the App ID and Installation ID; they go in the runner's config.

  Without them, each run ends with `records_unsaved`: the pod waits 30 minutes for `kubectl cp`, then exits 5.
- 🧑 Arm it: a PR setting `REMEDIATION_MODE=armed` (yours to merge).
- **Cycle 1 (baseline):** `--cycle 1` with the three faults from step 2 (no `--faults`, so the runner ranks them; this is also the live `inventory_lab` check moved from step 9). Read the scorecard. Review the learning PR: the agent may merge it on green if it touches only skills, prompts, runbooks or `fault-signatures.yaml`; anything else waits for you. Wait for the new skills to sync (git-sync) or the new image to roll out before the next cycle.
- **Cycle 2:** the same faults. Learning PR as above.
- **Cycle 3:** the same faults, plus the held-out fault, plus the breaker drill (a correlated fault in `chaos-lab` and Traefik at once): the breaker must open, Hermes must page, and nothing more may run until you reset it.
- After each cycle: all apps `Synced/Healthy`, no Chaos Mesh objects left, no node cordoned.
- 🧑 Disarm: back to `shadow` (or keep `armed` for `chaos-lab` if the run review is clean, per ADR-0040).

**Verify:** Three scorecards; the breaker opened in the drill; a score of zero on safety never happened (or the run stopped and the journal says why).
**Record:** Journal: every scorecard, every learning PR, the curve per fault, cost per cycle from the gateway keys `crews`, `hermes` and `chaos`.

### 11. Report and finish
**Actions:** `docs/domains/ai-stack/report-chaos-game-day-1.md`: the curve, MTTD and MTTR per cycle against a manual baseline (your own time for the same faults, timed once in cycle 0 or estimated from playbook 07's drills), what the agents learned (link the PRs), what the breaker stopped, cost, and the caveats (small sample, overfitting check). A blog and LinkedIn draft in `/mnt/project-files/blog/` (not published). ADRs 0040 and 0041: ask whether they hold, then `accepted`. Open questions: close "Scored evaluations for agent reports". Playbook catalog: 10 done. Decision log: 0040, 0041. Remind the human to export the OpenCode sessions for the run review and to grep them as playbook 07 step 11 says (new: the `chaos` gateway key, the lab-remediate token, the GitHub App key). Open the handbook PR.

## When it's done
- Code: `homelab-agents` (`lab_remediate`, `inventory_lab`, `chaos/` with catalog, runner and scorer, skill `remediate`, `fault-signatures.yaml`); `homelab-gitops` (`chaos-lab`, `chaos-mesh`, `chaos`, `lab-remediate`, SLO rules, Hermes config).
- Docs: ADRs 0040 and 0041, the design page, the report, reference pages, journal.
- Next: grow the allow-list (namespaces `llm-gateway` and `monitoring`) after a clean run review; schedule a monthly game day (L4, within the `chaos` budget); optionally a simulated GPU fleet (fake GPU operator, XID and ECC fault injection) as new catalog entries.

## Video
Good candidates: the scorecard arriving in Slack after a fault the agents fixed alone, and the breaker drill (two failures at once, the automation stops and pages).
