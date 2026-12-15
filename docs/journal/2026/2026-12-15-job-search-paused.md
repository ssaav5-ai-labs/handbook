---
type: journal
title: Job-search agent paused
description: The job-search agent from playbook 09 is shelved - CronJob suspended, MCP server and egress proxy at 0, Hermes's job-search posts paused - with what's kept and how to resume.
domain: career
tags: [job-search, hermes, mcp, argocd]
status: active
created: 2026-12-15
updated: 2026-12-15
visibility: public
reuse: lab-specific
related: [../../decisions/0036-job-search-agent-finds-human-applies.md, ../../domains/ai-stack/design-job-search.md, ../../domains/ai-stack/runbook-job-search.md, ../../../playbooks/09-job-search/PLAYBOOK.md]
blog: none
---

# 2026-12-15: Job-search agent paused

## Goal
Put the job-search agent aside and spend the time on career prep directly rather than on the tooling. Pause it, don't delete it: restarting should be a revert plus new credentials.

## What I did
- **homelab-gitops** ([#196](https://github.com/ssaav5-ai-labs/homelab-gitops/pull/196)): `job-triage` CronJob `suspend: true` (the backfill CronJob was already suspended); `job-search` MCP server and the `career` egress proxy scaled to 0. Manifests, SOPS secrets and the Argo CD app stay.
- **Hermes (by hand, after #196 merges):** pause the `job-search-daily` and `job-search-friday` cron jobs, which live in Hermes's own data, not in Git. The `job_search` MCP entry and the `job-search` skill stay in place.
- **Credentials to revoke (by hand):** the alert mailbox's IMAP app password, both `career-vault` deploy keys, the `jobs` gateway key and `JOBS_MCP_TOKEN`. Once revoked, the encrypted copies in Git are dead values.
- **Kept:** the code in `homelab-agents`, ADR-0036 (still the decision if this restarts), and the private `career-vault` (CVs, profile, tracker, drafts).

## Decisions made (link ADRs)
- Dropped a planned move of the job-search code and skill into a private repo. With the agent off, it buys little, and the public Git history keeps the old content anyway.
- No change to [ADR-0036](../../decisions/0036-job-search-agent-finds-human-applies.md): the decision stands; only the running system is paused.

## Next
To resume:
1. Revert homelab-gitops #196 and wait for Argo CD to sync `job-search`.
2. Make new credentials (IMAP app password, two deploy keys on `career-vault`, `jobs` gateway key, `JOBS_MCP_TOKEN`) and re-encrypt them into `platform/job-search/*.enc.yaml`, as in playbook 09.
3. Re-enable the two Hermes cron jobs (commands in `platform/hermes/cron-jobs.md`).
4. Check with the [runbook](../../domains/ai-stack/runbook-job-search.md): `hermes cron run job-search-daily` posts, and a manual `job-triage` Job writes a digest.
