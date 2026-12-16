---
type: adr
title: Design PRs get an advisory review from a different model family before Shawn decides
description: A devbox script sends design PRs (ADRs, roadmaps, playbooks, design and operating-model pages) through the gateway alias `review`, a model family different from the author's, posts the review as a PR comment, and the author answers with a disposition table; the reviewer never blocks or approves.
domain: operating-model
tags: [review, multi-model, llm-gateway, agents, governance, devbox]
status: proposed
created: 2026-12-15
updated: 2026-12-15
visibility: public
reuse: portable
related: [0008-vendor-neutral-ai-stack.md, 0038-claude-coordinates-changes-gitops-only-write-path.md, 0041-chaos-game-days-score-and-improve-agents.md, 0045-run-the-lab-as-agent-teams-by-function.md, ../domains/operating-model/reference-function-catalog.md, ../domains/operating-model/reference-agent-lifecycle.md]
supersedes: []
superseded_by: []
blog: candidate
---

# 0046. Design PRs get an advisory review from a different model family before Shawn decides

## Context
Design work in the lab follows a loop: I bring an idea, Claude proposes, we align, Claude writes the PR. On 2026-12-15 I added a step by hand: I pasted the merged roadmap into ChatGPT, brought its review back, and Claude applied most of it and pushed back on the rest with reasons. The result was clearly better, and the pushback mattered as much as the review.

Doing that by hand costs me copy-paste and only happens when I remember. The same idea already works elsewhere in the lab: the chaos judge panel uses a model family different from the agents it grades (ADR-0041), so a model isn't grading its own blind spots.

Constraints: every model call goes through the gateway with an alias (ADR-0008); the gateway is only reachable on the LAN; Claude's cloud sessions and GitHub Actions can't reach it; the devbox can, and Claude drives it through Remote Control (ADR-0038).

## Options considered
1. **Keep doing it by hand in ChatGPT.** Free with my subscription, and ChatGPT remembers my context. But it depends on me, leaves no record on the PR, and isn't repeatable.
2. **A GitHub Action that calls OpenRouter directly.** Runs on every PR without the devbox, but it needs a provider key in GitHub, bypasses the gateway (no budget, no traces, a vendor model ID in a repo) and breaks ADR-0008.
3. **A devbox script through a gateway alias, run by Claude after opening a design PR.** Uses the gateway's budgets, traces and aliases; the review lands on the PR; the reviewer can be swapped in the monthly alias review.
4. **A Hermes skill.** Hermes is for runtime operations (ADR-0038) and has no GitHub write access; this is change work.

## Decision
Option 3.

- **Alias `review`**, in the gateway config, set to a frontier model from a different family than the PR's author. Claude writes most design PRs, so it starts on OpenAI's current flagship through OpenRouter. When the author is another family, the reviewer is chosen so they differ (a second alias if needed). Its own gateway key with its own budget (5 USD per 30 days to start).
- **Script `scripts/review/review-pr`** on the devbox: reads the PR's diff, the repo's `AGENTS.md` and the documents the changed files link to, sends them with a fixed rubric (`scripts/review/rubric.md`), and posts the answer as a PR comment marked as an automated review, once per head commit. It refuses private repositories, so only public lab content ever reaches the reviewer.
- **Scope:** design PRs: ADRs, roadmaps, playbooks, patterns, design and operating-model pages, and any PR I ask to have reviewed. Not version bumps, routine fixes, learnings-only skill PRs or journal entries.
- **Disposition:** the author replies on the PR with a table, one row per finding: accepted, adjusted or rejected, each with a reason, then pushes the accepted changes. A reviewed PR isn't merged before its disposition is posted.
- **Advisory only.** The review never approves, blocks or merges anything. Merge rules stay as they are (ADR-0038 and the merge policy), and on design PRs the final call is mine.
- **Measured.** The share of findings accepted, adjusted and rejected, and the cost per review, go on the weekly scorecard (function EP-07). If almost everything is rejected, the reviewer or rubric changes; if almost everything is accepted, the author's prompts or templates change.
- A pasted review from a chat assistant gets the same disposition treatment.

## Consequences
- Every design PR carries an independent critique and the author's answer to it: a visible record of where models disagreed, useful for me and for blog posts.
- A cost per review of about 0.1-0.5 USD at current prices (first dry run, 44k input tokens: 0.53 USD, 0.10 USD when the provider cached the prompt), so the 5 USD budget covers roughly 10-50 reviews a month; context size is the main lever and one more step before a design PR merges.
- The API reviewer has none of ChatGPT's memory of me; it only knows what the script sends. Good context selection (the linked documents) matters.
- Lab content goes to one more provider through OpenRouter. Only public repos are sent.
- Revisit if reviews stop changing outcomes for a month (then sample instead of reviewing every design PR), or when an IDP template (wave 6) can run the review as part of a golden path.

## In a team or enterprise setting
This is a design review with a second, independent reviewer, the way architecture review boards work, but cheap enough to run on every design change. In a company the reviewer models would be approved by the AI governance function, the rubric would include the company's architecture principles and compliance checks, the review would run in CI against an internal gateway, and the disposition table is the evidence an auditor or architecture board looks for: findings, decisions, and who made them.
