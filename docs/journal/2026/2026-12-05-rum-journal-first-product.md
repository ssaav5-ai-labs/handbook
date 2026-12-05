---
type: journal
title: The first AI-factory product, a rum advent calendar tasting journal
description: A small, real product shipped through a homelab-gitops PR before the factory exists; its code lives in homelab-gitops for now, as a ConfigMap on a stock Python image.
domain: products
tags: [products, ai-factory, gitops, argo-cd, ghcr]
status: active
created: 2026-12-05
updated: 2026-12-05
visibility: public
reuse: lab-specific
blog: candidate
---

# 2026-12-05: The first product, a rum advent calendar tasting journal

## Goal
Host the tasting journal for the *24 Days of Rum (Green Edition)* advent calendar on the lab, so the phone and laptop share one journal. The calendar started on 1 December, so a usable version matters more than polish. It is also the first run of the products row of [ADR-0038](../../decisions/0038-claude-coordinates-changes-gitops-only-write-path.md): app repo PR -> CI -> Argo CD, starting at autonomy L2.

## What I did
- Started from a working single-page journal (bottle tracker, flavour lexicon, ratings, analytics, JSON/CSV export) that kept everything in the browser's `localStorage`.
- Added a Python standard-library server: `GET /api/journal`, and `PUT /api/journal` that saves only the changed days, merged by day number, so two devices editing different days never overwrite each other. Every save keeps a rolling backup (last 50) on the volume.
- The page still caches locally, keeps working when the server is down and syncs when it is back. On first load against an empty server it uploads the notes the browser already had.
- Shipped it through `homelab-gitops` only: the code sits in `platform/rum-journal/app/`, Kustomize packs it into a ConfigMap, and it runs on a pinned stock `python:3.13-slim` image. CI runs its unit tests. A change to any app file changes the ConfigMap hash, so Argo CD rolls the pod.
- `homelab-gitops`: `apps/rum-journal.yaml` and `platform/rum-journal/` (restricted namespace, 1 Gi `local-path` PVC kept on delete per [ADR-0032](../../decisions/0032-argo-cd-apps-delete-resources-stateful-data-kept.md), non-root read-only container, default-deny NetworkPolicy with ingress only from Traefik, LAN ingress like the other lab UIs).

## What broke and how I fixed it
Nothing yet.

## Decisions made (link ADRs)
- No product repo yet. The usual shape is one public repo per product with an image built by CI; I skipped it to get the journal up mid-calendar. It is a standard-library app, so the ConfigMap route needs no image, no registry and no secret. Move it to its own repo when it needs dependencies or a build.
- Small choices: the app uses the `platform` AppProject for now, because `bootstrap/project.yaml` is applied by hand and a `products` project would need a manual `kubectl apply`.

## Follow-ups
- A `products` AppProject limited to product namespaces.
- Vendor the Tailwind CSS the page loads from a CDN, so the page has no third-party runtime dependency.
- Reach it from the phone away from home once the Tailscale open question is settled.
