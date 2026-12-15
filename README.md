# handbook

[![docs](https://github.com/ssaav5-ai-labs/handbook/actions/workflows/docs.yml/badge.svg)](https://github.com/ssaav5-ai-labs/handbook/actions/workflows/docs.yml) ![last commit](https://img.shields.io/github/last-commit/ssaav5-ai-labs/handbook) [![handbook](https://img.shields.io/badge/docs-handbook-0b7285)](https://ssaav5-ai-labs.github.io/handbook/)

**The knowledge base behind the lab: every architecture decision, AI-first playbook, runbook and journal entry, written for engineers and AI agents.**

Part of [ssaav5-ai-labs](https://github.com/ssaav5-ai-labs): an AI-native platform engineering lab, production-inspired, where AI agents operate Kubernetes behind human approval gates.

**Site: [ssaav5-ai-labs.github.io/handbook](https://ssaav5-ai-labs.github.io/handbook/)**

[![Handbook site landing page](docs/assets/handbook-home.png)](https://ssaav5-ai-labs.github.io/handbook/)

## What this shows

- **Decisions written down, start to finish.** 40+ ADRs with context, options and trade-offs, including the ones that were superseded and why. Start with the [decision log](docs/decisions/index.md).
- **AI-first playbooks.** Each part of the lab was built by an AI agent following a written playbook: a few manual steps, one kickoff prompt, then guided steps that verify themselves and record decisions. See the [catalog](docs/playbooks/index.md) and [how an agent runs one](playbooks/RUNNING.md).
- **Operations you can audit.** Runbooks per domain, a dated journal, and reports such as [chaos game day 1](docs/domains/ai-stack/report-chaos-game-day-1.md).
- **Docs as code.** Markdown with typed frontmatter, gitleaks and a strict site build on every PR, and an `llms.txt` so agents can read the whole handbook.

## Where this sits

This repo is the highlighted layer.

```mermaid
flowchart TB
    HB["<b>handbook</b><br/>40+ ADRs · 14 playbooks · runbooks<br/>written for engineers and AI agents"]

    subgraph AI["AI operations · homelab-agents"]
        direction LR
        H["Hermes<br/>triages alerts in Slack"] --> C["CrewAI SRE crews<br/>read-only MCP tools"]
        H --> R["lab-remediate<br/>allow-listed fixes,<br/>rate limits + breaker"]
        X["Chaos runner<br/>scores every incident"]
    end

    subgraph PL["Platform · homelab-gitops"]
        direction LR
        A["Argo CD app-of-apps<br/>SOPS-encrypted secrets"]
        G["LLM gateway<br/>fast · code · reason"]
        M["Grafana Cloud<br/>alert rules as code"]
    end

    subgraph IN["Infrastructure · homelab-infra"]
        direction LR
        K["k3s HA<br/>3 etcd servers + kube-vip"]
        P["Proxmox<br/>3 nodes, OpenTofu"]
    end

    HB -. "decisions and playbooks" .-> AI
    AI -->|"pull requests"| PL
    PL -->|"Argo CD sync"| IN

    style HB fill:#fff4d6,stroke:#e8590c,stroke-width:3px
```

## Key design choices

| Choice | Why | Decision |
|---|---|---|
| Record decisions as ADRs | Context survives changes of direction and of role | [ADR-0001](https://github.com/ssaav5-ai-labs/handbook/blob/main/docs/decisions/0001-record-decisions-as-adrs.md) |
| Markdown in Git as the system of record | Readable by humans and agents, reviewed like code | [ADR-0002](https://github.com/ssaav5-ai-labs/handbook/blob/main/docs/decisions/0002-markdown-in-git-as-system-of-record.md) |
| One central handbook; code repos point here | One place to read before acting in any repo | [ADR-0003](https://github.com/ssaav5-ai-labs/handbook/blob/main/docs/decisions/0003-central-handbook-repo.md) |
| AI-first playbooks instead of command lists | Repeatable builds that check themselves and record what happened | [ADR-0007](https://github.com/ssaav5-ai-labs/handbook/blob/main/docs/decisions/0007-ai-first-playbooks.md) |
| Vendor-neutral AI stack behind one gateway | No lock-in to a model or provider | [ADR-0008](https://github.com/ssaav5-ai-labs/handbook/blob/main/docs/decisions/0008-vendor-neutral-ai-stack.md) |

## Layout

- `docs/` is the site: [decisions](docs/decisions/), [domains](docs/domains/), [journal](docs/journal/), [open questions](docs/open-questions/), [patterns](docs/patterns/).
- `playbooks/` holds the AI-first setup playbooks; `templates/` one template per doc type.
- How it all fits: [knowledge system](docs/meta/knowledge-system.md). AI agents read [AGENTS.md](AGENTS.md) first.

Local preview: `pip install -r requirements.txt && mkdocs serve`

## What I'd do next

- Publish the first blog posts from the journal and game day reports.
- Move the site to Zensical, the maintained successor to Material for MkDocs, at its 1.0 or early 2027.
