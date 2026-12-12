---
type: adr
title: Agent skills learn through gated PRs; humans approve only security-boundary changes, from Slack
description: Hermes's own skill patches and the retro crew's lessons reach Hermes only as PRs that pass an eval gate and a blinding check; learnings-only PRs merge without a human, security-boundary changes need a human approval surfaced in Slack and given in GitHub.
domain: ai-stack
tags: [hermes, skills, evals, game-day, hitl, slack, auto-remediation]
status: accepted
created: 2026-12-11
updated: 2026-12-12
visibility: public
reuse: portable
related: [0009-hermes-for-local-automation.md, 0038-claude-coordinates-changes-gitops-only-write-path.md, 0040-guarded-auto-remediation-with-circuit-breaker.md, 0041-chaos-game-days-score-and-improve-agents.md, ../domains/ai-stack/report-chaos-game-day-1.md, ../domains/ai-stack/howto-promote-hermes-skill.md]
supersedes: []
superseded_by: []
blog: candidate
---

# 0044. Agent skills learn through gated PRs; humans approve only security-boundary changes, from Slack

## Context
Game day 1 improved scores by fixing the test harness; no agent skill or prompt changed between cycles. Game day 2 is meant to show the agents themselves getting better, with each gain traceable to a skill change.

Two sources of improvement exist:
- **Hermes's native learning.** It writes skill patches by itself, but with `skills.write_approval: true` they wait in a pending queue that only a human can export (`kubectl exec`).
- **A retro crew** (not yet built) that compares each incident report with the hidden truth.

Constraints: keep humans out of routine changes; never let a learned change widen what agents may do; never let the answer key leak into skills; work from a phone.

## Options considered
1. **Turn `write_approval` off.** Fastest, but changes apply live, can't be scored or rolled back, and untrusted alert text could become a permanent instruction.
2. **A human reviews every skill PR.** Safe, but slow, and it defeats the point of a learning loop.
3. **Gated PRs with a security boundary (chosen).** Every change arrives as a PR; automated gates decide routine ones; a human approves only boundary changes.

For the human approval itself:
- **(a) Slack card that links to the PR; approve in the GitHub mobile app (chosen).** Nothing to build; GitHub records a human review.
- **(b) Slack button sets a required `human-approved` check.** Stays inside Slack, but needs an approver service to build and secure, and the record is a Slack click, not a GitHub review. Revisit if (a) proves annoying.

## Decision
- Hermes keeps `write_approval: true`. An exporter turns its pending patches into homelab-agents PRs (`source:hermes`); the retro crew opens PRs too (`source:retro`). Neither can merge.
- Every skill PR must pass an **eval gate** (replayed episodes: no fault's score may drop) and a **blinding check** (no fault IDs, chaos terms or catalog wording).
- **Learnings-only** PRs that pass both are merged by Claude under ADR-0038, with no human.
- **Security-boundary** changes always need a human: the `remediate` skill, a signature's `action`, any `requires_toolsets` change, lab-remediate policy, lab-actions tools, RBAC, and scoring code.
- All human decisions arrive as cards in `#homelab-approvals`: arm and disarm, breaker reset and judge-disagreement labels are decided in Slack; boundary PRs link to GitHub, where the human approves in the mobile app.
- Timeouts take the safe default: reject or hold, the breaker stays open, the game day pauses. Only the operator's Slack user ID can act; every click is logged to the records repo.
- During a game day the harness is frozen and Hermes's memory is reset before each cycle, so score changes trace to merged skill PRs.

## Consequences
- Learning runs mostly unattended, and every change is reviewable, attributable and reversible in Git.
- New pieces to build: the exporter, eval gate, blinding check, retro crew, boundary labelling, approval cards, harness freeze and memory reset (homelab-agents #79–#85), plus PR-only GitHub Apps.
- Slack becomes an approval key: the operator's Slack account needs 2FA.
- The eval gate is only as good as the recorded episodes; held-out faults are still needed to catch overfitting.
- Revisit option (b) if boundary PRs become frequent.

## In a team or enterprise setting
The same split applies: automated evaluation decides changes to *how well* an agent works; named owners approve changes to *what it may do*. Approvals belong where on-call people already are (Slack or Teams), with the system of record (GitHub, the change tool) capturing the decision, and silence defaulting to the safe outcome.
