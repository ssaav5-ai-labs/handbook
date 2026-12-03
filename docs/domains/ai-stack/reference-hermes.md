---
type: reference
title: Hermes Agent reference
description: Hermes is the lab chat operator - deployed on k3s from Git, answers in Slack with read-only cluster access, diagnoses Grafana Cloud alerts, writes reviewed skills.
domain: ai-stack
tags: [hermes, agents, slack, grafana-cloud, skills, k3s, argocd]
status: draft
created: 2026-11-04
updated: 2026-12-03
visibility: public
reuse: lab-specific
blog: none
---

# Hermes Agent reference

Hermes is the lab operator assistant: you DM it in Slack, it checks the cluster with kubectl and answers. Alerts get a first diagnosis. Skills it writes are reviewed and merged into homelab-agents.

## Where skills live

- Reviewed skills: https://github.com/ssaav5-ai-labs/homelab-agents, hermes-skills/
- git-sync sidecar pulls main every 5 minutes into a worktree under `/git` (read-only), and an `--exechook-command` mirrors `hermes-skills/` into a stable `/skills` emptyDir (`cp -R` per skill dir, deleting dirs no longer upstream).
- `skills.external_dirs` points at `/skills` (set by the `seed` init container), not `/git/current`. Hermes resolves the external-dir path once and caches it, so pointing at the git-sync worktree symlink left a stale path after git-sync swapped the `--link` target and deleted the old worktree — the "Skill not found" bug.
- The copy hook must not preserve attributes on the root-owned `/skills` mount: the first version used `cp -a`, which tried to set timestamps on `/skills` and failed with EPERM (git-sync runs as UID 65533), so it retried every 3s and git-sync never advanced. Plain `cp -R` per skill dir avoids touching the mount's own metadata.
- Hermes writes new skills into /opt/data/skills/ with write_approval on; promote by PR

## How a skill reaches Hermes

1. Write or improve a hermes-skills/name/SKILL.md in homelab-agents
2. Open a PR; CI runs check-skills.sh, shellcheck, gitleaks
3. Merge to main
4. git-sync picks it up within 5 minutes
5. Hermes reads it on next session start or skills reload

## Initial skills

- lab-status: read-only cluster health summary
- alert-triage: diagnose a Grafana alert with targeted checks; 0.3.0 hands off to `remediate` after the crew report
- remediate (0.1.0, playbook 10 step 6): after a crew diagnosis with medium or high confidence, map the evidence to at most one action through `fault-signatures.yaml` (first match wins, default *report, don't act*), call it on `lab_remediate`, and post an incident report (detected, confidence, signature, action, result, RCA, evidence). The only skill allowed to change the cluster without a click.

## Alerts

Two rules in the `lab` group of `platform/monitoring/rules.yaml` watch Hermes:

- `HermesDown` (warning): the hermes Deployment has no available replicas for 10m — chat and alert diagnosis are off, plain Slack alerts still work.
- `HermesBudgetLow` (info): `litellm_remaining_api_key_budget_metric{api_key_alias="hermes"} < 1` for 15m — the hermes virtual key is nearly out of budget.

## MCP servers

Hermes' managed scope honours `mcp_servers` (unlike `skills.external_dirs`, which playbook 06
found it ignores). Toolsets are skill-derived: a skill's `requires_toolsets` frontmatter
selects the servers a run gets; there is no `cron` toolset flag in v0.22.7.

| Server | URL | Tools | Trust |
|---|---|---|---|
| `crews` | `http://sre-crews.sre.svc:8000/mcp` | `investigate_alert`, `weekly_capacity_report`, `find_runbook` | `untrusted` |
| `lab_actions` | `http://lab-actions.sre.svc:8000/mcp` | `restart_workload`, `reset_breaker` (closes lab-remediate's breaker) | `untrusted` (Allow once per call) |
| `lab_remediate` | `http://lab-remediate.sre.svc:8000/mcp` | `delete_pod`, `restart_workload`, `sync_app`, `cordon_node`, `uncordon_node`, `breaker_status` | `full` (no click; the server's policy decides, ADR-0040) |

- Trust `untrusted`: every interactive call asks in Slack before running; cron and
  unattended sessions deny the call outright (read-only tools only).
- Trust `full` (only `lab_remediate`): no click. Hermes v0.22.7 has two tiers, `full` and `untrusted`; an unrecognized value (such as `trusted`) falls back to `untrusted` with a warning, and an omitted one means `full`. `full` only skips the approval prompt for write-capable tools; `tools.include` still limits what Hermes sees. The server refuses anything outside its
  allow-list (namespace `chaos-lab`, app `chaos-lab`, never `k3s-03`), rate limits and
  circuit breaker, and in `shadow` mode (the default) it decides and logs but doesn't act.
  `SOUL.md` limits it to the `remediate` skill. Egress: `allow-egress-lab-remediate`.
- Auth: `Authorization: Bearer ${CREWS_MCP_TOKEN}` (same value as the crews pod, in
  `secret.enc.yaml`); `${LAB_ACTIONS_TOKEN}` and `${LAB_REMEDIATE_TOKEN}` likewise.
- Fallback rule: the `alert-triage` skill (0.2.0) calls `investigate_alert` for
  `warning`/`critical`; if the tool errors, times out or reports "busy", the skill falls
  back to the playbook 06 checks and says the crew was not available.

## Cron jobs

Cron jobs live in Hermes' state DB (`/opt/data`), not GitOps. They are created once by
hand; the exact `hermes cron create` commands are recorded in
`platform/hermes/cron-jobs.md` for a rebuild. List them with:

```bash
kubectl -n hermes exec deploy/hermes -c hermes -- hermes cron list
```

| Job | Schedule | Skill | Deliver (Slack) | Timezone |
|---|---|---|---|---|
| `daily-lab-status` | `0 8 * * *` | lab-status | #homelab-alerts | Europe/Dublin |
| `grafana-alerts` | `every 2m` | alert-triage | #homelab-alerts | — |
| `capacity-report` | `0 8 * * 1` | capacity-report | #homelab-alerts | Europe/Dublin |
| `job-search-daily` | `30 7 * * 1-5` | job-search | #job-search | Europe/Dublin |
| `job-search-friday` | `0 16 * * 5` | job-search | #job-search | Europe/Dublin |

Cron sessions run with `cron_mode: deny`, so write tools (`draft_application`,
`set_status`) can never be called unattended; the operator replies in the Slack thread and
the agent maps those to the write tools in an interactive session.

## Resources

Right-sized from a 3-day peak working-set (peak × 1.25, rounded to 16 Mi; limit = max(2× request, peak + 128 Mi); Hermes limit floored at 1.5 Gi):

| Container | Request | Limit |
|---|---|---|
| hermes | 576 Mi | 1536 Mi (1.5 Gi) |
| git-sync | 48 Mi | 160 Mi |