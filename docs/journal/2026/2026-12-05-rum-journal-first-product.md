---
type: journal
title: The first AI-factory product, a rum advent calendar tasting journal
description: A small, real product to exercise the product change loop - its own public repo, CI to GHCR, deployed by a homelab-gitops PR - before the factory itself exists.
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
- New public repo `ssaav5-ai-labs/rum-journal` with the usual code-repo shape (README, `AGENTS.md`, `CLAUDE.md`), CI (gitleaks, unit tests, Docker build, container smoke test) and an image workflow that pushes `ghcr.io/ssaav5-ai-labs/rum-journal:sha-<short>` on `main`.
- `homelab-gitops`: `apps/rum-journal.yaml` and `platform/rum-journal/` (restricted namespace, 1 Gi `local-path` PVC kept on delete per [ADR-0032](../../decisions/0032-argo-cd-apps-delete-resources-stateful-data-kept.md), non-root read-only container, default-deny NetworkPolicy with ingress only from Traefik, LAN ingress like the other lab UIs).

## What broke and how I fixed it
Nothing yet.

## Decisions made (link ADRs)
- None new. Small choices: the app uses the `platform` AppProject for now, because `bootstrap/project.yaml` is applied by hand and a `products` project would need a manual `kubectl apply`.

## Follow-ups
- A `products` AppProject limited to product namespaces.
- Vendor the Tailwind CSS the page loads from a CDN, so the page has no third-party runtime dependency.
- Reach it from the phone away from home once the Tailscale open question is settled.
