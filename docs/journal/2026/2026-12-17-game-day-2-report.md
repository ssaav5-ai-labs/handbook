---
type: journal
title: Game day 2 confirmed - 297 to about 457 out of 500
description: The confirming cycle after the three-loop switch, a Slack-split report the runner missed, and the game day 2 report.
domain: ai-stack
tags: [game-day, evals, hermes, runbooks]
status: active
created: 2026-12-17
updated: 2026-12-17
visibility: public
reuse: lab-specific
related: [../../domains/ai-stack/report-chaos-game-day-2.md, ../../decisions/0047-iterate-on-agent-skills-in-three-loops.md, ../../decisions/0048-score-remediation-not-mentions-of-chaos-tooling.md]
blog: candidate
---

# 2026-12-17: Game day 2 confirmed

- **gd2d baseline (16 Dec): 408.** Two scoring fixes followed (homelab-agents #127): a correct page is scored on time to page, so the breaker drill can reach 100, and the F5 rubric accepts a report that names the network-fault experiment. Shawn chose both.
- **Bench:** retro lesson #126 (one correlated incident across namespaces, then page) went from 34.9 to 37.4 out of 40 on 10 recorded breaker drills, with right action at 100%. It was merged. The bench took about 3 hours, so #128 now replays only the newest 3 episodes per fault, and replies are no longer cut off at 8k tokens.
- **Confirming cycle gd2f: 383 as measured.** F2 95, F3 20, F8 94, F5 88, B1 86. F3's 20 was the runner's miss: Slack split Hermes' correct report into two posts, and neither half matched. Shawn chose to count it from the Slack post (about 94, so about 457 in total) and confirm the fix (#129) with one F3 trial, instead of rerunning the full cycle.
- **First run of each new game day skipped every slot.** The runner checks Hermes once, and a pod under 2 minutes old with no "connected" log line fails. The workaround is to wait 3 minutes after a Hermes restart; the fix is pending.
- **F3 trial after the fix: 100.** The first trial (15:03) was void: Hermes restarted mid-slot, and `root` was self-healing the lab Applications every 5 minutes because of `syncPolicy: {}` (gitops #211 leaves it out). The rerun at 23:04 read the split report correctly.
- Report: [game day 2](../../domains/ai-stack/report-chaos-game-day-2.md).
