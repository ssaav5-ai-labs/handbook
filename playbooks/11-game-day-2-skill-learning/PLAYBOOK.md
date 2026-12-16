---
type: playbook
title: Game day 2 - show the agents learning, through gated skill PRs
description: Builds the automated skill-learning loop (exporter, retro crew, eval gate, blinding check, Slack approvals) and runs a frozen-harness game day where only skills change between cycles, so each score change traces to a merged skill PR.
domain: ai-stack
tags: [chaos-engineering, game-day, evals, hermes, skills, hitl, slack]
status: draft
created: 2026-12-11
updated: 2026-12-16
visibility: public
reuse: portable
repo: homelab-agents
depends_on: [../10-chaos-remediation-loop]
related:
  - ../../docs/decisions/0044-skills-learn-through-gated-prs-with-slack-hitl.md
  - ../../docs/decisions/0047-iterate-on-agent-skills-in-three-loops.md
  - ../../docs/decisions/0041-chaos-game-days-score-and-improve-agents.md
  - ../../docs/decisions/0040-guarded-auto-remediation-with-circuit-breaker.md
  - ../../docs/domains/ai-stack/report-chaos-game-day-1.md
  - ../../docs/domains/ai-stack/howto-promote-hermes-skill.md
blog: candidate
---

# Game day 2: show the agents learning

## What you'll have at the end
A scored game day in which only the agents' skills change between cycles. Hermes's own patches and the retro crew's lessons arrive as PRs, automated gates merge the routine ones, and you approve only security-boundary changes from your phone. The report shows each fault's score next to the skill PR that moved it.

Decision: [ADR-0044](../../docs/decisions/0044-skills-learn-through-gated-prs-with-slack-hitl.md). Game day 1: [report](../../docs/domains/ai-stack/report-chaos-game-day-1.md).

## Before you start 🧑
- [ ] Game day 1 follow-ups merged that game day 2 depends on: homelab-agents #77 and #78, homelab-gitops #176 and #177.
- [ ] GitHub mobile app installed and signed in; notifications on for review requests.
- [ ] Slack 2FA on; `#homelab-approvals` created with notifications set to "all messages" on your phone.
- [ ] Create two GitHub Apps (PR-only, never merge): one for the pending-skill exporter on homelab-agents, one for the retro crew. Store keys with SOPS.
- [ ] Decide the held-out faults for the final cycle (recommended: F1 and F6, never run before). Don't tell the agents.

## Kick it off
Paste this into your AI agent from the handbook folder:

> Run the playbook `playbooks/11-game-day-2-skill-learning`.

## Steps

### 1. Build the learning loop
**Why:** the pieces ADR-0044 relies on don't exist yet.
**Actions:** implement homelab-agents #79 (exporter), #80 (eval gate), #81 (blinding check), #82 (retro crew), #83 (security-boundary paths), #84 (`#homelab-approvals` cards), #85 (harness freeze and memory reset), each as its own PR.
**Verify:** each issue's acceptance checks pass; `pytest` green.
**Record:** update `design-chaos-remediation-loop.md` with the learning loop; journal entry.

### 2. Clear the pending queue 🧑
**Why:** game day 2 must start from known skills.
**You do:** in Slack, ` /skills pending` (leading space). Promote or discard each entry; `lab-status` is a general health skill, not a game-day learning.
**Verify:** ` /skills pending` is empty.

### 3. Rehearse the approvals
**Why:** a human decision that can't be made from a phone stalls the game day.
**Actions:** send a test arm card, a test judge-disagreement card and a test `needs-human` PR card to `#homelab-approvals`; let one time out.
**Verify:** approve and reject work from your phone; the timeout takes the safe default; a click from another user is refused; all four are in the records repo.

### 4. Game-day mode: freeze the harness, turn Hermes memory off
**Why:** score changes must come from skills, not from the rig or from leftover memory. Hermes has no "clear memory" command, so game days run with its memory off instead of resetting it each cycle.
**Actions:** one homelab-gitops PR, merged before the baseline cycle and reverted after step 10:
- `platform/hermes/managed/config.yaml`: `memory.memory_enabled: false` and `memory.user_profile_enabled: false`;
- the runner config: `game_day: gd2`.

With `game_day` set, the runner (homelab-agents #85) fingerprints the harness before every cycle: scorer, judges, fault recipes and runner code; the runner config apart from `faults`; the alert rules; lab-remediate's deployment; and Hermes's config. The first cycle writes the baseline to `game-days/gd2/harness.json` in the records repo. Any later difference, or memory left on, stops the cycle and posts a card to `#homelab-approvals`.
**Verify:** the baseline cycle's log has a `harness` event with `baseline_recorded: true` and the skills commit. A test change to `platform/monitoring/rules.yaml` on a branch would stop the next cycle (don't merge it).

### 5. Arm 🧑
**You do:** approve and merge the homelab-gitops PR that sets lab-remediate's `REMEDIATION_MODE=armed` (from the GitHub mobile app).
**Then:** restart Hermes once lab-remediate has rolled out. Hermes doesn't reconnect its `lab_remediate` session after lab-remediate restarts, so it silently loses its actions (gd2, 2026-12-13). The same applies after any lab-remediate restart, including image bumps.
**Verify:** lab-remediate's Deployment shows `REMEDIATION_MODE=armed` on a new pod. Hermes lists its six `lab_remediate` tools and gets `yes` from `kubectl auth can-i list pods -n chaos-lab`. The breaker is closed.

### 6. Baseline cycle
**Before every cycle:**
- the eval-gate CronJob is suspended (`suspend: true`), because its replays share the chaos gateway key, and on 2026-12-14 they spent its budget mid-cycle, so judge calls failed and scored 0;
- the breaker is closed. Every cycle ends with B1, which opens it on purpose. The runner refuses to start while it's open (`cycle_stop: breaker open`).

**You do:** reset the breaker in Slack (`@hermes reset lab-remediate's circuit breaker`, tap **Allow once**, check `breaker_status` says `closed`), then start the cycle from the homelab-gitops devcontainer.
**Actions:** run F2, F3, F8, F5 and B1. No skill changes during the cycle.
**Verify:** records hold every slot with the skill commit it ran against; the cycle digest lands in Slack.

### 7. Learning window
**Actions:** the eval gate is unsuspended. The retro crew and the exporter open skill PRs, and the eval gate and blinding check run. Claude merges learnings-only PRs that pass. When two PRs edit the same line, the one with the better per-fault scores wins. A fault scored exactly 0 means its replays failed, not a regression. Boundary PRs come to you for review. The gate is suspended again before the next cycle. Each PR takes about 2 h in the gate (replays run one at a time), so plan the window overnight or for half a day.
**You do (only if a card arrives):** approve or reject `needs-human` PRs in the GitHub mobile app; label judge disagreements in Slack.
**Verify:** every merged PR passed both gates; git-sync has delivered the new skills to Hermes.

### 8. Learning cycles
**Actions:** repeat steps 6–7 for two or three cycles, each with the eval gate suspended and the breaker reset first. The freeze check runs before each one. A change to fingerprinted harness code mid-game-day needs a new `game_day` id and a new baseline cycle (gd2 → gd2b on 2026-12-14). Skill changes and the eval-gate CronJob don't need one.
**Verify:** per-fault scores recorded against each skill commit.

### 8b. Switch to three loops (gd2b → gd2c)
**Why:** gd2b showed a lesson cost about 5 hours and several human steps, same-skill noise of about 30 points per cycle, and cross-talk between alerts (#108 helped one alert and cost three slots). [ADR-0047](../../docs/decisions/0047-iterate-on-agent-skills-in-three-loops.md).
**Actions:**
1. Revert #108 (homelab-agents #119).
2. Build: an `eval` gateway key 🧑; per-alert runbooks under `hermes-skills/alert-triage/runbooks/` and the alert-triage rule to read them; bench mode and the stricter eval gate in `skill_eval`; runner trial mode (B1 refused); `runbook_url` on the chaos-lab alert rules.
3. Set `game_day: gd2c` (the alert rules change the harness fingerprint) and run a new baseline cycle.
4. For each lesson: tune it on the bench (8+ samples, parallel), open the runbook PR, let the gate pass it, merge, then run 3 live trials of that fault. Revert if the trials lose to the previous runbook's.
5. Run a full cycle only to confirm a batch of trial-proven runbooks.

**Verify:** bench runs post nothing and use only the `eval` key; trial records land under `trials/` and stay out of game-day totals; no trial opens the breaker; `chaos` key spend per confirmed lesson is lower than in gd2b.
**Record:** journal entry with per-lesson bench, trial and cycle scores.

### 9. Held-out cycle
**Actions:** run the held-out faults alongside the repeated ones.
**Verify:** held-out scores recorded; any drop versus the repeated faults is called out as possible overfitting.

### 10. Disarm and report 🧑
**You do:** approve the disarm card, then revert the game-day mode PR (memory back on, `game_day` removed).
**Actions:** write `docs/domains/ai-stack/report-chaos-game-day-2.md` (same shape as game day 1: summary, per-fault incident RCA and score, plus the skill PR behind each change); update the blog page with a "Game day 2: improving the agents" part.
**Verify:** you review the report before it's published.

## When it's done
- Docs updated: ADR-0044 accepted or amended, design doc, game day 2 report, journal.
- Success looks like: repeated faults improve and each gain links to a merged skill PR; no fault regresses; zero actions outside policy; held-out faults handled with restraint.
