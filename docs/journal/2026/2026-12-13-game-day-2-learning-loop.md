---
type: journal
title: Game day 2 learning loop built and wired
description: Playbook 11 step 1 and setup - exporter, eval gate, blinding, retro crew, boundary paths, approval cards and harness freeze, deployed and in game-day mode.
domain: ai-stack
tags: [chaos-engineering, game-day, hermes, skills, evals, github-apps]
status: active
created: 2026-12-13
updated: 2026-12-13
visibility: public
reuse: lab-specific
related: [../../decisions/0044-skills-learn-through-gated-prs-with-slack-hitl.md, ../../domains/ai-stack/design-chaos-remediation-loop.md, ../../../playbooks/11-game-day-2-skill-learning/PLAYBOOK.md]
blog: candidate
---

# 2026-12-13: Game day 2 learning loop built and wired

## Goal
Show the agents getting better through skills alone: Hermes's native skill writes and a retro crew's lessons land as gated PRs, with a human in the loop only for security-boundary changes (ADR-0044, playbook 11).

## What I did
- **homelab-agents:** boundary labelling and CODEOWNERS (#83), the blinding check, required on every PR (#81), `#homelab-approvals` cards with operator-only thread replies (#84), harness freeze and memory check (#85), the eval gate (#80), the pending-skill exporter (#79) and the retro crew (#82, PR #94). The blinding rules moved into `sre_crews/blinding.py` so the retro crew and CI share them.
- **GitHub Apps:** homelab-chaos-retro, which already wrote the records, now also opens retro PRs and posts eval-gate statuses on homelab-agents. It runs in the runner's pod, so a second App's key would have sat in the same Secret. A new homelab-skill-exporter App, installed on homelab-agents only, has its key in its own Secret so the Hermes container can't read it. Neither App can bypass `protect-main`.
- **homelab-gitops:** retro and eval-gate wiring (#182, #183), the exporter sidecar (#184), image `sha-11ad415` (#185), and game-day mode: Hermes memory off and `game_day: gd2` (#186). The chaos gateway key gained the `code` alias for the eval gate.

## What broke and how I fixed it
- The exporter's first live PR (homelab-agents #95, the queued `lab-status` skill) dropped SKILL.md's opening `---`. `check-skills` failed and the boundary check read the broken frontmatter as a metadata change, so the gates did their job. Fix in #96: restore a missing opener and skip exports that match `main`. #95 was closed unmerged; it also cleared the pending queue (step 2).
- Installing the exporter App defaulted to "All repositories"; it was narrowed to homelab-agents before installing.
- `check-versions.sh` now fails on any sre-crews pin under `platform/`, so bumps can't miss the new Hermes sidecar and eval-gate pins.

## Decisions made (link ADRs)
- [ADR-0044](../../decisions/0044-skills-learn-through-gated-prs-with-slack-hitl.md): skills learn through gated PRs; HITL in Slack and the GitHub mobile app.
- The retro crew reuses the runner's App; the exporter gets its own App because it runs next to Hermes.

## Next
Playbook 11 step 5: arm, then the baseline cycle (F2, F3, F8, F5, B1). Held-out faults to decide (recommended F1 and F6).
