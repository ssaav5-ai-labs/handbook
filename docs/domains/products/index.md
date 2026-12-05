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
| Rum journal | `homelab-gitops/platform/rum-journal/app/` (no own repo yet) | `rum-journal` namespace, LAN ingress | Tasting journal for the 24 Days of Rum advent calendar; see the [2026-12-05 journal](../../journal/2026/2026-12-05-rum-journal-first-product.md) |

```
homelab-gitops PR (app code + manifests) --CI--> main --> Argo CD
   --> ConfigMap (app code) + stock python image --> Deployment + PVC (journal.json, rolling backups)
```

The rum journal is the exception that proves the default: small enough to ship as a ConfigMap. Products with dependencies get their own repo and a GHCR image.
