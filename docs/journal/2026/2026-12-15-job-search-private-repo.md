---
type: journal
title: Job-search code moved to a private repo
description: Moved the job-search MCP server, triage and crew out of public homelab-agents into private homelab-job-search, history kept; image name and gitops unchanged.
domain: career
tags: [job-search, github, privacy]
status: active
created: 2026-12-15
updated: 2026-12-15
visibility: public
reuse: lab-specific
related: [2026-12-15-job-search-paused.md, ../../decisions/0036-job-search-agent-finds-human-applies.md, ../../domains/ai-stack/design-job-search.md]
blog: none
---

# 2026-12-15: Job-search code moved to a private repo

## Goal
Keep the job-search code out of the public portfolio repos. The org page and site present the lab as AI-native platform engineering, and a job-search tool in `homelab-agents` reads off-message there.

## What I did
- Created the private repo `ssaav5-ai-labs/homelab-job-search` (by hand, `gh repo create --private`).
- Seeded its `main` with `git subtree split -P job-search` from `homelab-agents`, so the 26 commits and their PR numbers come along. Files sit at the repo root.
- Added CI (gitleaks, no-real-PII, ruff, pytest, docker build, uid check), an image workflow that still pushes `ghcr.io/ssaav5-ai-labs/job-search`, `AGENTS.md` and `CODEOWNERS`.
- Removed `job-search/`, its CI steps and `image-job-search.yml` from `homelab-agents`. The Hermes skill `hermes-skills/job-search/` stays there, because Hermes syncs its skills from that repo.
- Gave the new repo Write on the ghcr package (by hand: package settings, *Manage Actions access*).

## Decisions made (link ADRs)
- This reverses the "dropped a planned move" line in [the pause entry](2026-12-15-job-search-paused.md), later the same day: Shawn chose the move for the portfolio's sake.
- The old code stays in `homelab-agents`' public history. Rewriting history would break every merged PR link.
- The image stays public, so the cluster needs no pull secret. No change to `homelab-gitops`.
- No `main` ruleset: the free plan can't enforce one on a private repo (the same exception as `homelab-chaos-records`).

## Next
- If job search resumes, follow the steps in the pause entry. Image bumps now come from `homelab-job-search` merges.
