---
type: howto
title: How to add an agent action
description: How a new write action reaches the lab's agents - either click-gated in lab-actions (ADR-0029) or unattended in lab-remediate (ADR-0040) - with the narrowest RBAC, an admission policy where RBAC can't be narrow enough, tests, and a PR in both repos.
domain: ai-stack
tags: [mcp, hermes, rbac, admission-policy, validatingadmissionpolicy, auto-remediation, guardrails]
status: draft
created: 2026-12-03
updated: 2026-12-04
visibility: public
reuse: portable
related: [reference-sre-crews.md, reference-hermes.md, design-chaos-remediation-loop.md, ../../decisions/0029-agent-writes-only-through-an-approval-gated-mcp-server.md, ../../decisions/0040-guarded-auto-remediation-with-circuit-breaker.md, ../../decisions/0038-claude-coordinates-changes-gitops-only-write-path.md]
blog: none
---

# How to add an agent action

An *action* is a tool that changes the cluster. The crews only read; every write the agents make goes through one of two MCP servers in namespace `sre`, both built from the crews image with their own entry points:

| Path | Server | Who approves each call | Decision |
| --- | --- | --- | --- |
| **Click-gated** | `lab-actions` (`crews/src/sre_crews/lab_actions.py`) | You, in Slack ("Allow once"); unattended sessions are denied | [ADR-0029](../../decisions/0029-agent-writes-only-through-an-approval-gated-mcp-server.md) |
| **Unattended** | `lab-remediate` (`crews/src/sre_crews/lab_remediate.py`) | Nobody per call: a policy in code (allow-lists, preconditions, rate limits, circuit breaker, modes) | [ADR-0040](../../decisions/0040-guarded-auto-remediation-with-circuit-breaker.md) |

Anything that changes *desired state* (scaling, an image, a config value, a limit) is neither: it's a PR to `homelab-gitops`, which Argo CD syncs ([ADR-0038](../../decisions/0038-claude-coordinates-changes-gitops-only-write-path.md)).

## Prerequisites
- Playbook 07 done (`lab-actions` running); for the unattended path, playbook 10 step 5 done (`lab-remediate` running in shadow mode).
- A clone of `homelab-agents` and `homelab-gitops`, and `uv` for the crews tests.

## Choose the path
Put the action on the **unattended** path only if all of these hold; otherwise it's click-gated (or a PR):
1. **Reversible** without a human: the controller or Argo CD puts things back (deleting a pod, a sync, a cordon).
2. **No drift:** it doesn't change anything Argo CD manages, so self-heal won't fight it. `kubectl rollout restart` fails this (it edits the pod template); deleting pods one at a time passes.
3. **Small blast radius:** one pod, one app or one node per call, in allow-listed namespaces only, never `k3s-03`.
4. **Self-verifiable:** the server can check the result itself (pod Ready, app `Synced/Healthy`, node condition).
5. A **run review** (a game day, ADR-0041) showed the agents pick it correctly in shadow mode.

## Steps

### 1. The tool (homelab-agents)
- **Click-gated:** add an `@mcp.tool(annotations=ToolAnnotations(destructiveHint=True))` to `lab_actions.py`. Refuse before any API call: a namespace outside `ALLOWED_NAMESPACES`, a workload in `DENIED_WORKLOADS`. Log the request, the refusal or the result.
- **Unattended:** add a `plan_<action>(cluster, …)` to `lab_remediate.py` that checks the live preconditions (raise `Refused` with a plain reason) and returns a `Plan(target, node_action, execute, verify)`; add the tool, which calls `run(action, args, reason, planner)`. `run` applies, in order: mode (`off` refuses everything), static refusals (`static_refusal`: namespaces minus the hard floor, apps, protected nodes), the breaker (missing state means open), the correlated-failure check, your preconditions, the rate limits, then records the attempt *before* acting, and in `armed` mode executes and verifies. Don't bypass `run`.
- **The target** is what the rate limit counts. Pick the stable thing (the workload, not the pod name: a replacement pod would otherwise be a new target).
- **Tests** in `crews/tests/`: every precondition, the refusal before any API call, and for the unattended path: shadow mode doing nothing, the rate limit, and that a failed verification counts towards the breaker. The tests use a fake store and a fake cluster; no cluster is needed. `uv run ruff check && uv run pytest` in `crews/`.

### 2. RBAC: the narrowest Role (homelab-gitops)
- One ServiceAccount per server (`lab-actions`, `lab-remediate`), never shared.
- **Namespaced writes** go in a Role in the target namespace, kept with that namespace's app (for example `platform/chaos-lab/lab-remediate-rbac.yaml`, `platform/llm-gateway/lab-actions-rbac.yaml`), not in `platform/sre-crews`: the `agents` AppProject can't deploy into other namespaces, and the Role should disappear with the namespace.
- Use `resourceNames` whenever the object is known (the `chaos-lab` Application, the breaker's ConfigMap). Don't put state in a Lease: Argo CD excludes Leases by default, so Git can't create one.
- **Reads** come from the shared read-only `hermes-reader` ClusterRole (bind it, don't write a new cluster-wide read role). It is a copy of the built-in `view` role plus nodes, storage, metrics, Argo CD and monitoring reads ([ADR-0042](../../decisions/0042-lab-agents-read-through-a-copy-of-view.md)): ConfigMaps yes; Secrets, RBAC objects, exec, attach, port-forward, `*/proxy` and Chaos Mesh objects never. Need another kind? Add it to the extras explicitly, with an admission-test case; never a `*`.
- No `create` unless the action is creating something; state objects come from Git, so a fresh install starts in its safe state.

### 3. Admission policy where RBAC can't be narrow enough
RBAC grants verbs on resources. It can't say "only this field", "not that node" or "only `.operation`". When the action needs a verb that is wider than the action (`patch nodes` for a cordon, `patch applications` for a sync), add a **ValidatingAdmissionPolicy** that applies only to the server's ServiceAccount and denies everything but the intended change:

```yaml
apiVersion: admissionregistration.k8s.io/v1
kind: ValidatingAdmissionPolicy
metadata:
  name: lab-remediate-node-guard
spec:
  failurePolicy: Fail
  matchConstraints:
    resourceRules:
      - apiGroups: [""]
        apiVersions: ["v1"]
        operations: ["UPDATE"]
        resources: ["nodes", "nodes/status"]
  matchConditions:
    - name: only-lab-remediate
      expression: request.userInfo.username == 'system:serviceaccount:sre:lab-remediate'
  validations:
    - expression: object.metadata.name != 'k3s-03'
      message: "lab-remediate may not change node k3s-03"
    - expression: >-
        object.metadata.?labels.orValue({}) == oldObject.metadata.?labels.orValue({}) &&
        object.spec.?taints.orValue([]) == oldObject.spec.?taints.orValue([])
      message: "lab-remediate may only change spec.unschedulable on a node"
```

with a `ValidatingAdmissionPolicyBinding` using `validationActions: [Deny]`. The real policies are in `homelab-gitops/platform/agent-access/lab-remediate-guard.yaml`.

Rules for these policies:
- **Compare old and new**, field by field, for everything the action must not touch (labels, annotations, finalizers, `spec`); don't compare whole `metadata` (resourceVersion and managedFields always change).
- **Absent is not empty in CEL.** `request.subResource` is missing on a plain update, so write `!has(request.subResource) || request.subResource == ''`, and use `.?field.orValue(default)` for optional fields. A policy that errors denies (`failurePolicy: Fail`), so a mistake here blocks the action; test it.
- **Keep the guard out of the guarded app.** The policies live in the `agent-access` app (the `platform` project, self-heal on), not with the server, so the agent's own app can't change its guard and the `agents` AppProject needs no admission kinds.
- **Test it against a real API server** before the PR: `homelab-gitops/scripts/test-admission-guard.sh` starts a throwaway kube-apiserver (envtest), applies the real RBAC and policy files, and checks allow and deny cases as the impersonated ServiceAccount. Add a case for every new rule.

### 4. Wire it up
- The server's Deployment, Service and NetworkPolicy (ingress only from Hermes; egress only DNS and the API server) in `platform/sre-crews/`.
- A new server needs a token: 🧑 `openssl rand -hex 32`, then `sops edit` the server's `*-secret.enc.yaml` and Hermes' `secret.enc.yaml` with the same key. The agent never creates or edits an encrypted file; it adds the KSOPS generator to the kustomization *after* the encrypted file exists.
- Hermes: an egress NetworkPolicy to the server, and the server in `platform/hermes/managed/config.yaml`: `trust: untrusted` for click-gated servers, `trust: full` only for `lab-remediate`. Hermes (v0.22.7) knows only those two values: anything else, `trusted` included, is logged as unrecognized and treated as `untrusted`, and an omitted `trust` means `full`, so always write it. `full` only skips the per-call approval prompt; the `tools.include` list still applies. `SOUL.md` says when each may be used.
- A new image: after the `homelab-agents` PR merges, read the digest with `scripts/image-digest.sh` and bump `SRE_CREWS_IMAGE` everywhere it appears (`check-versions.sh` fails otherwise). Never type a digest.

### 5. PRs
One PR per repo, both linking this page and the ADR. The `homelab-gitops` PR body lists every grant in a table (what, why, and whether it is wider than the action) and what the admission policy blocks, so the RBAC review is a read, not a search.

## Verify
- RBAC, from your admin kubeconfig: `kubectl auth can-i --as=system:serviceaccount:sre:<server> <verb> <resource> -n <ns>` is `yes` for the action's namespace and `no` for `hermes`, `get secrets` is `no`.
- The admission policy, with a server-side dry run as the ServiceAccount (needs impersonation, so it's your check): the intended change is allowed, a change outside it is denied with the policy's message. For example `kubectl --as=system:serviceaccount:sre:lab-remediate patch node k3s-01 --type=merge -p '{"metadata":{"labels":{"x":"1"}}}' --dry-run=server` is denied.
- Click-gated: Hermes shows the approval card; **Deny** changes nothing; **Allow once** acts; a call outside the allow-list is refused whatever you answer.
- Unattended: in shadow mode the server logs `policy=allow`, `shadow: not executed`; a second call on the same target within 15 minutes logs `policy=deny` with a rate-limit reason and opens the breaker.

## Undo / rollback
- Remove the tool in a `homelab-agents` PR and its Role in a `homelab-gitops` PR; Argo CD prunes the Role.
- Stop the unattended path at once without a deploy: set `REMEDIATION_MODE=off` (a one-line PR), or leave the breaker open (it stays open until you reset it).

## Related decisions
- [ADR-0029](../../decisions/0029-agent-writes-only-through-an-approval-gated-mcp-server.md): every write behind an approval gate.
- [ADR-0040](../../decisions/0040-guarded-auto-remediation-with-circuit-breaker.md): the unattended path, its allow-list, rate limits and breaker.
- [ADR-0038](../../decisions/0038-claude-coordinates-changes-gitops-only-write-path.md): desired state changes only through Git.
