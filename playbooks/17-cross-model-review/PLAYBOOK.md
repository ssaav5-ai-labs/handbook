---
type: playbook
title: Cross-model design review
description: Design PRs get an automated, advisory review from a different model family (gateway alias `review`), posted as a PR comment by a devbox script, and the author answers with a disposition table.
domain: operating-model
tags: [review, multi-model, llm-gateway, devbox, agents]
status: draft
created: 2026-12-15
updated: 2026-12-15
visibility: public
reuse: portable
repo: handbook
depends_on: [02c-devbox, 05-monitoring-gateway]
related: [../../docs/decisions/0046-cross-model-review-of-design-changes.md, ../../docs/decisions/0038-claude-coordinates-changes-gitops-only-write-path.md, ../../docs/domains/workstation/howto-devbox-agent-user.md, ../../docs/domains/ai-stack/reference-gateway.md]
blog: candidate
---

# Cross-model design review

## What you'll have at the end
After Claude opens a design PR, it runs one command on the devbox. A model from another family reviews the PR against a fixed rubric and the review appears as a PR comment. Claude answers with a disposition table (accepted, adjusted, rejected, with reasons) and pushes the accepted changes, and you make the final call. See [ADR-0046](../../docs/decisions/0046-cross-model-review-of-design-changes.md).

```
Claude (thread) ──PR──► GitHub
   │ Remote Control
   ▼
devbox: scripts/review/review-pr <repo> <pr>
   ├─ gh api: diff, AGENTS.md, linked docs (public repos only)
   ├─ gateway alias `review` ──► OpenRouter ──► other model family
   └─ gh pr comment: review (once per commit)
Claude ──► disposition table + fixes ──► Shawn decides
```

## Before you start 🧑
- [ ] Merge the gateway alias PR in `homelab-gitops` ([#204](https://github.com/ssaav5-ai-labs/homelab-gitops/pull/204), adds `review`; it sends lab content to a new upstream provider, so it's your call) and check that Argo CD synced `llm-gateway`.
- [ ] Devbox agent user and Remote Control working (playbook 02c, [howto-devbox-agent-user](../../docs/domains/workstation/howto-devbox-agent-user.md)).
- [ ] OpenRouter credit available (a review costs roughly 0.1-0.6 USD at the time of writing, depending on prompt caching).

## Kick it off
From a Claude thread with the devbox connected:

> Run the playbook `playbooks/17-cross-model-review`.

## Steps

### 1. Check the alias 
**Why:** the script calls only `review`; the alias must exist and point to a different model family from the author's.
**Model:** none (read-only checks).
**Questions:** Keep OpenAI's flagship as the reviewer? *Default: yes, while Claude writes the design PRs.*
**Actions:** read `platform/llm-gateway/config.yaml` on `main` in `homelab-gitops`; check the `llm-gateway` Application is Synced and Healthy.
**Verify:** `kubectl get application llm-gateway -n argocd` shows Synced/Healthy; the config on `main` has `model_name: review`.
**Record:** journal entry.

### 2. Create the review key 🧑
**Why:** its own key gives the review its own budget and its own line in the cost report (FIN-01), and the devbox's general key stays unchanged.
**You do:** in a plain shell in the `homelab-gitops` dev container (`hbx homelab-gitops`, not inside OpenCode), where `LLM_GATEWAY_KEY` is the master key. `/key/*` is not on the Ingress, so port-forward first:

```bash
kubectl -n llm-gateway port-forward svc/litellm 4000:4000 >/dev/null 2>&1 &
sleep 2
curl -s http://localhost:4000/key/generate \
  -H "Authorization: Bearer $LLM_GATEWAY_KEY" -H 'Content-Type: application/json' \
  -d '{"key_alias":"review-devbox","models":["review"],"max_budget":5,"budget_duration":"30d","rpm_limit":10,"metadata":{"client":"review-pr"}}' \
  | jq -r .key
kill %1
```

 Then add it on the devbox VM as the `agent` user (prompt `agent@devbox`, not a dev container; see [where you are](../../docs/domains/workstation/howto-devbox-agent-user.md#where-you-are-four-shells)): `read -rsp 'key: ' K; echo; printf 'REVIEW_GATEWAY_KEY=%s\n' "$K" >> ~/.agent-env; unset K`. The key is printed once by `/key/generate`; never paste it into a chat. Store it in your password manager.
**Verify:** at `agent@devbox`, `hostname; awk -F= '/^REVIEW_GATEWAY_KEY=/{print NR": length "length($2)}' ~/.agent-env` prints `devbox` and one line with a non-zero length (never the value).
**Record:** journal entry (key alias and budget, never the key).

### 3. Allow the script without a prompt 🧑
**Why:** the review posts one advisory comment and refuses private repos, so it doesn't need a prompt each time; everything else keeps its rules.
**You do:** on the devbox as `agent`: `cd ~/work/handbook && git pull && scripts/devbox-claude-permissions.sh`, then restart Claude Code in tmux.
**Verify:** `/permissions` in Claude Code lists `Bash(~/work/handbook/scripts/review/review-pr *)` under allow.
**Record:** none.

### 4. Dry run on a merged design PR
**Why:** check context selection and cost before anything is posted.
**Actions:** `~/work/handbook/scripts/review/review-pr ssaav5-ai-labs/handbook 125 --dry-run`; read `/tmp/agent/review/ssaav5-ai-labs-handbook-125.review.md` and the `.context.md` next to it.
**Verify:** the review has the rubric's sections (Verdict, Strengths, Findings, Questions); the header shows the model and a cost under 1 USD; `.context.md` lists `AGENTS.md` and the linked docs.
**Record:** journal: tokens, cost, how many findings would have been accepted.

### 5. First live review
**Why:** prove the whole loop on a real design PR.
**Actions:** on the next design PR Claude opens (or one you name), run `review-pr <repo> <pr>`. Claude reads the comment, posts the disposition table as a PR comment, pushes accepted changes and tells you in the thread.
**Verify:** the PR has the review comment (marker `cross-model-review sha=`) and a disposition table; a second run at the same commit prints "already reviewed".
**Record:** journal; the disposition counts go on the scorecard (EP-07).

### 6. Make it routine
**Why:** the loop only helps if it runs every time.
**Actions:** add to `AGENTS.md` under *When writing*: design PRs (ADRs, roadmaps, playbooks, patterns, design and operating-model pages) get a cross-model review and a disposition table before merge (ADR-0046). Set ADR-0046 to `accepted` if you agree.
**Verify:** the PR with these edits was itself reviewed by the loop.
**Record:** ADR-0046 status, journal, playbook catalog status `done`.

## When it's done
- Docs updated: [ADR-0046](../../docs/decisions/0046-cross-model-review-of-design-changes.md), [function catalogue EP-07](../../docs/domains/operating-model/reference-function-catalog.md), `AGENTS.md`.
- Next: wave 1 of the [operating-model roadmap](../../docs/domains/operating-model/roadmap.md) (playbook 12), whose PRs are the first routine users of this loop.
