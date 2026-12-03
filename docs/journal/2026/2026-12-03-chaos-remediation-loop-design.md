---
type: journal
title: Designing a self-improving remediation loop for the SRE agents
description: Why and how the lab's AI on-call gets unattended, guarded remediation and a scored chaos harness that runs three improvement cycles; ADR-0040 and ADR-0041 proposed, playbook 10 written.
domain: ai-stack
tags: [chaos-engineering, auto-remediation, circuit-breaker, evals, hermes, crewai, game-day]
status: active
created: 2026-12-03
updated: 2026-12-03
visibility: public
reuse: lab-specific
blog: candidate
---

# 2026-12-03: Designing a self-improving remediation loop

## Goal
Show, with numbers, that the lab's agents can detect, fix, verify and explain failures, and that they get better when their mistakes are fed back to them. Two of my ideas merged into one loop: a chaos harness that inventories the cluster, picks likely failures, injects them, scores the response and updates skills and memories over three cycles; and Hermes plus the crews growing from "advise" to "remediate, validate, explain".

## What I did
- Read where the agents stand: read-only crews, one click-gated write action (ADR-0029), no scored evaluations yet (open question since playbook 07).
- Proposed [ADR-0040](../../decisions/0040-guarded-auto-remediation-with-circuit-breaker.md): a second MCP server, `lab-remediate`, that Hermes may call without a click, with four reversible actions, preconditions, rate limits, a fail-closed circuit breaker, shadow mode and self-verification.
- Proposed [ADR-0041](../../decisions/0041-chaos-game-days-score-and-improve-agents.md): Chaos Mesh in a sacrificial `chaos-lab` namespace with an SLO and burn-rate alerts, a separate `chaos-runner` that knows the ground truth and scores, learnings as PRs, three cycles with a held-out fault.
- Wrote the [design](../../domains/ai-stack/design-chaos-remediation-loop.md) (fault catalog, scorecard) and [playbook 10](https://github.com/ssaav5-ai-labs/handbook/blob/main/playbooks/10-chaos-remediation-loop/PLAYBOOK.md).

## What broke and how I fixed it
Nothing ran yet.

## Decisions made (link ADRs)
- Policy in code, not in the prompt: the agent decides what, the policy engine decides whether (ADR-0040).
- The judge is separate from the judged, and learnings are reviewed PRs, not opaque agent memory (ADR-0041).
- Restraint is scored: some faults are correctly fixed by doing nothing.

## Next
- Build it through the ADR-0038 phase 2 path (Claude Code on the devbox delegating to `opencode run`), starting with steps 1 to 4.
- Game day: three cycles, then the report and a blog draft.

## Update: ADR-0038 phase 2 gate run (17:55)
- I set up the devbox `agent` user (how-to steps 1 to 5 and 9) from my own shell. Two snags: `ssh debian@<ip>` skips the `~/.ssh/homelab` key (use `ssh devbox`), and pasting a block that starts with `sudo -iu agent` swallows the rest of the paste.
- Claude, over Remote Control as `agent`, did steps 6 to 8 and every Verify check with nothing pasted by me: `gh`, `kubectl`, `jq` and OpenCode 1.19.3 in `~/.local/bin`, five clones in `~/work`, the delegation config (0 `ask` rules), read-only RBAC confirmed, no access to `/home/debian` or Docker, all 10 Argo CD apps Synced/Healthy, and a read-only `opencode run` answered through the gateway (`code` alias). Gate passed.
- Fixes: the delegation script now also allows `~/work/**` (the devbox's repo folder) as an external directory, and the how-to lists `jq` and the OpenCode install location.
