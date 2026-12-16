---
type: journal
title: First cross-model review - the roadmap gets a rework verdict
description: Playbook 17's dry run reviewed the roadmap update (PR 125) through the gateway's review alias; 12 findings, 11 applied, cost 0.10-0.53 USD per run.
domain: operating-model
tags: [review, gateway, roadmap, adr-0046]
status: active
created: 2026-12-16
updated: 2026-12-16
visibility: public
reuse: portable
related: [../../decisions/0046-cross-model-review-of-design-changes.md, ../../../playbooks/17-cross-model-review/PLAYBOOK.md, ../../domains/operating-model/roadmap.md]
blog: candidate
---

# First cross-model review

## What I did
- Put the `review-devbox` gateway key in the agent user's env file on the devbox and ran `review-pr ssaav5-ai-labs/handbook 125 --dry-run` (playbook 17, step 4). Nothing was posted.
- Input was 44k tokens (AGENTS.md plus 16 linked ADRs and domain pages) and output 2k. The first run cost 0.53 USD; a rerun cost 0.10 USD with the prompt cached. Both runs gave the same verdict, **rework**, with largely the same 12 findings.
- Claude answered with a disposition per finding and applied the accepted ones in one PR.

## Dispositions
| # | Finding | Disposition |
|---|---|---|
| 1 | Grafana history can't supply acknowledged/mitigated/closed times | Accept: a named source per state; unknown stays unknown |
| 2 | AGT-01 ownership moves to the AI Factory without an ADR | Accept: `platform-engineering` stays accountable |
| 3 | Lifecycle doesn't inherit ADR-0044 checks or ADR-0038 ceilings | Accept |
| 4 | `access_review` needs RBAC the crews' reader lacks; audit bodies | Accept: separate scoped collector, metadata-only audit |
| 5 | Retirement assumes dedicated identities; crews share them | Accept |
| 6 | Node name in the roadmap counts as a real hostname | Reject: a cluster node name used across the handbook, not a DNS name or address |
| 7 | Journal bullet rewritten instead of appended | Accept: restored |
| 8 | Failed-gate procedure ignores in-flight work and non-waivable controls | Accept |
| 9 | W2 "closed" conflicts with 30-day closure; W6 standard-change path | Accept |
| 10 | Cost attribution needs task IDs; retirement rule undefined | Adjust: task ID and outcome in W1; valuation deferred to W5 |
| 11 | Deploy claims too broad; gateway keys for non-model tools | Accept: Hermes cron marked as a known exception |
| 12 | Identity expiry by type; card and repo checks; restore pass criterion | Accept |

## Learned
- 11 of 12 findings were worth taking, mostly consistency against accepted ADRs, which is what a second model family is for.
- Cost is higher than the ADR's first guess ("tens of cents"): context size drives it, so trimming related docs is the lever.
- The script printed the alias, not the model; it now reads the gateway's model header.
