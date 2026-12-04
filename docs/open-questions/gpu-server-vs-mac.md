---
type: question
title: A GPU server or a Mac for local inference and fine-tuning?
description: If the lab gets local model hardware, whether it should be a Linux box with a CUDA card joined to k3s, or a Mac (or another unified-memory machine), and when to buy.
domain: ai-stack
tags: [gpu, local-models, vllm, qlora, k3s, hardware]
status: proposed
created: 2026-12-04
updated: 2026-12-04
visibility: public
related:
  - fine-tune-remediation-model.md
  - ../decisions/0008-vendor-neutral-ai-stack.md
---

# A GPU server or a Mac for local inference and fine-tuning?

## Why it matters
LLM use in the lab is growing (Hermes, the crews, the chaos loop, coding agents), and the [fine-tuning question](fine-tune-remediation-model.md) needs somewhere to serve an adapter. Cloud serving around the clock is expensive (an L40S 24/7 is about $1,100 a month on Crusoe), and the `local` gateway alias has no model behind it yet.

## Options
- **Linux box with a CUDA card, joined to k3s as a GPU node.** Proxmox passthrough into a k3s VM (or a bare k3s agent), the NVIDIA GPU operator, vLLM behind its own gateway alias, deployed by Argo CD like everything else. vLLM multi-LoRA and QLoRA training are CUDA-first, and prefill (prompt processing) is fast, which matters for agent loops with long contexts and concurrent calls. GPU nodes on Kubernetes (operator, scheduling, time-slicing, DCGM metrics in Grafana) are also the AI-factory skill set, and they make playbook 10's "simulated GPU fleet" real. Costs: power and noise (a 3090-class card draws about 350 W under load, little at idle), and a new host.
- **A Mac with lots of unified memory.** Quiet, low power, runs bigger models than a 24 GB card (70B-class at 128 GB+). MLX and llama.cpp work well for chat, but prefill is slower, there's no vLLM-style per-request adapter switching, training is slower, and macOS can't be a k3s node, so it would live outside Git and Argo CD. It makes sense if it also replaces the 8 GB laptop as the daily machine, which is a different purchase.
- **AMD Strix Halo (or similar unified-memory x86).** Big memory for the price, Linux-friendly, but ROCm support for vLLM multi-LoRA and QLoRA lags CUDA, and prefill is slow next to a discrete card.
- **Stay on cloud.** Rent GPU hours for training and game-day serving; API models through the gateway for on-call.

## Leaning toward
A **used 24 GB CUDA card** (3090 class) in a new Linux tower, joined to k3s as a GPU node; 32–48 GB (one 5090-class card or two 24 GB cards) if the 27B base is needed. Not a Mac or Strix Halo for this job: prefill speed, vLLM multi-LoRA and QLoRA all favour CUDA.

**The host:** the current Proxmox nodes are mini PCs (`pve03` is an i7-12700T) with no room or power for a full-size card, so it would be a new tower: ATX, an 850 W+ PSU, 64 GB RAM.

## Blocked on / decide by
In this order:
1. Playbook 10 step 8 produces episode records.
2. A **replay eval** of 9B-class models on those episodes, on rented GPU hours (a few dollars), shows whether a small local model is good enough to keep on call.
3. Only then buy, and write a playbook for the GPU node (passthrough, GPU operator, vLLM, gateway alias).
