---
type: explanation
title: Products
description: Overview of the products domain - what exists, how it fits, links to how-tos, runbooks and decisions.
domain: products
status: draft
visibility: public
reuse: lab-specific
created: 2026-10-20
updated: 2026-12-05
---

# Products

Products are apps built on the lab and shipped through the products row of [ADR-0038](../../decisions/0038-claude-coordinates-changes-gitops-only-write-path.md): one public repo per product, CI publishes an image to GHCR, and a `homelab-gitops` PR pins that image for Argo CD to deploy. Products start at autonomy L2.

## What exists

| Product | Repo | Runs as | Notes |
|---|---|---|---|
| Rum journal | [`rum-journal`](https://github.com/ssaav5-ai-labs/rum-journal) | `rum-journal` namespace, LAN ingress | Tasting journal for the 24 Days of Rum advent calendar; see the [2026-12-05 journal](../../journal/2026/2026-12-05-rum-journal-first-product.md) |

```
rum-journal repo --PR/CI--> main --image workflow--> ghcr.io/ssaav5-ai-labs/rum-journal:sha-<short>
homelab-gitops PR (pin tag@digest) --> Argo CD --> Deployment + PVC (journal.json, rolling backups)
```
