---
type: question
title: Fine-tune a small or quantized model (QLoRA) on game-day episodes for remediation decisions?
description: Whether the chaos game days' episode records should train a small model for the evidence → signature → action decision, and what it would take.
domain: ai-stack
tags: [fine-tuning, qlora, evals, game-day, auto-remediation, local-models]
status: proposed
created: 2026-12-04
updated: 2026-12-04
visibility: public
related:
  - ../decisions/0040-guarded-auto-remediation-with-circuit-breaker.md
  - ../decisions/0041-chaos-game-days-score-and-improve-agents.md
  - ../domains/ai-stack/design-chaos-remediation-loop.md
  - gpu-server-vs-mac.md
---

# Fine-tune a small or quantized model (QLoRA) on game-day episodes for remediation decisions?

## Why it matters
Each game day writes one JSONL record per episode: the alert, the tool calls and evidence the agents saw, the signature and action they chose, the policy decision, the per-part score, and, in a separate field, the ground truth (design page, "Episode records"). That is labelled data for the one decision that matters most in the loop: *given this evidence, which signature and which action, if any?* A small model tuned on it could make that decision cheaply and locally. Prompts and `fault-signatures.yaml` may also get there without training, and a model tuned on a dozen faults could just memorise them.

## Options
- **Don't fine-tune; keep improving prompts and signatures.** The current loop (ADR-0041): reviewed PRs to skills, prompts and `fault-signatures.yaml`. Cheap and reviewable, but it doesn't make the decision cheaper or local.
- **Replay-evaluate first, then decide.** Feed recorded episodes (everything except `truth`) to the `local` alias and other small models through the gateway, and score their signature and action choices against `truth` and the chosen-by-Hermes baseline. No training. This tells us whether a small model is already good enough, or how far off it is.
- **QLoRA on a small open model.** Train only the narrow task: evidence → signature → action, plus the shape of the `lab_remediate` tool call (the required arguments; see the malformed `delete_pod` in the step 6 drill). Not the RCA prose, not the triage. A 4-bit base with a LoRA adapter, trained on a rented GPU for a few hours (the lab has no GPU), served through its own gateway alias so Hermes or the crews can switch to it like any other model.

## Leaning toward
Not yet. Collect episodes first, then replay-evaluate the `local` alias and small models; train only if a small model is close but not good enough.

- **Data volume:** a three-cycle run gives about 10 episodes (3 faults × 3 cycles, plus the held-out fault and the breaker drill), and they repeat the same faults. A useful fine-tune needs hundreds of varied episodes, so dozens of game days, or synthetic variations of the recorded ones (different pods, timings, noise). That is the real constraint.
- **Scope:** only the decision and the tool-call shape. The RCA and the report stay with the general model.
- **Evaluation:** a held-out set of episodes, including faults never trained on (partitions, latency: the held-out rule applies here too), plus the overfitting check the game-day report already does.
- **Boundary:** the policy engine (`lab-remediate`, ADR-0040) stays the boundary whatever model decides: allow-lists, rate limits and the breaker don't change, and a tuned model gets no tool the current one doesn't have.
- **Serving:** its own gateway alias (ADR-0008), so the switch is a config change and reversible. `local` has no Ollama behind it yet.

## Model and serving options (checked 2026-12-04)
- **Base: dense, Apache 2.0.** Start with **Qwen3.5-9B** (about 6 GB at Q4 per InsiderLLM; fits an 8 GB card for inference), step up to **Qwen3.6-27B** dense (about 17 GB at Q4) if the 9B's replay eval falls short. Dense keeps QLoRA training simple and cheap: the whole model is the adapter's base, with no expert routing to tune around. Check the license on each model card before training.
- **MoE deferred as a LoRA base:** Qwen3.6-35B-A3B (about 24 GB at Q4) and Gemma 4 26B-A4B (about 15 GB at Q4; it forces a reasoning trace, so tool calls need `enable_thinking=false`). vLLM serves LoRA on MoE since 0.15 (`fused_moe_lora`), so serving isn't the blocker; training is: all experts must sit in memory, and adapters on routed experts are less predictable. Revisit if a dense base isn't enough.
- **Serving: vLLM multi-LoRA**, one base model with adapters swapped per request, **one adapter per gateway alias** (ADR-0008), so Hermes or the crews switch by changing an alias and switch back the same way. vLLM's post benchmarks 8 adapters of rank 32 loaded in parallel; typical ranks are 16 to 64.
- **One adapter first:** `sre-remediation`, trained on the evidence → signature → action decision and the tool-call shape. Split per domain (Kubernetes, CI/CD and Argo CD, observability, Terraform, Proxmox) only when the evals show the domains interfering, because each domain needs its own scored ground-truth loop (faults, a guarded action server, a scorer) before it has data worth training on.
- **Hardware:** multi-LoRA serving needs a GPU. CPU inference with llama.cpp is too slow for agent loops (InsiderLLM measures 5 to 15 seconds per local tool call even on an RTX 3090, and a remediation is several calls). Training on a rented GPU; serving needs a GPU in or near the lab, which is its own decision.
- Memory figures vary between sources and with quantization and context length (InsiderLLM's are Q4 weights only; it also warns that a Q4 KV cache degrades tool calling). Measure on the real card before choosing.

Sources: [InsiderLLM, function calling with local LLMs](https://insiderllm.com/guides/function-calling-local-llms) (updated 2026-11-04); [vLLM, multi-LoRA serving for MoE models](https://vllm.ai/blog/2026-02-26-multi-lora) (2026-02-26).

## Cost (checked 2026-12-04)
Crusoe on-demand prices per GPU-hour ([crusoe.ai/cloud/pricing](https://www.crusoe.ai/cloud/pricing), billed per hour or second, no minimum; spot not priced on the page). The page lists names and prices in separate blocks, so the pairing below is read by order: check it before relying on a single figure.

| GPU | $/GPU-hr |
| --- | --- |
| L40S 48 GB | 1.50 |
| A100 80 GB PCIe | 2.00 |
| A100 80 GB SXM | 2.30 |
| H100 80 GB | 4.50 |
| H200 141 GB | 5.40 |

**Training** (QLoRA, 4-bit base; about 1,000 episodes × 6k tokens × 3 epochs ≈ 18M tokens; throughput is a rule of thumb, ±2×):

| Base | GPU | One run | Realistic total (3–5 runs, evals, setup) |
| --- | --- | --- | --- |
| Qwen3.5-9B | 1× L40S | 2–4 h, about $3–6 | about $20–50 |
| Qwen3.6-27B | 1× H100 | 5–8 h, about $25–35 | about $100–200 |

Training is cheap; the episodes are the constraint, not the GPU bill.

**Serving** is the cost that matters: an L40S running 24/7 is about $1,100 a month (an H100 about $3,300). Game-day-only serving (a few hours per game day) costs a few dollars, but that's an evaluation setup, not an on-call model.

**If buying hardware:** prefer a used 24 GB CUDA card in a Linux box, joined to k3s as a GPU node (Proxmox passthrough, NVIDIA GPU operator, vLLM behind its own gateway alias), over a Mac or an AMD Strix Halo machine. vLLM multi-LoRA and QLoRA training are CUDA-first, and prompt processing (prefill) speed matters for agent loops with long contexts; unified-memory machines run bigger models but prefill and serve concurrent calls slower. The Proxmox nodes are mini PCs with no room for a full-size card, so it would be a new tower. **Buy only after the replay eval** shows a small model is worth serving. The options and the host are in [GPU server or Mac](gpu-server-vs-mac.md).

## Prior art (checked 2026-12-04)
- **AMaslovskyi/qwen-devops-foundation-lora:** a LoRA on Qwen3-8B, Apache 2.0, for generic DevOps Q&A; self-reported eval 0.60; little adoption. Not a remediation decision model.
- **Resolve AI SRE-1** (2026-11-18): a 27B model RL-tuned on Qwen3.8-27B for SRE work; the weights don't appear to be open.
- **SREGym** (arXiv 2605.07161): 90 live Kubernetes scenarios with fault injectors and a scorer, open source. A candidate source of extra faults for the catalog, and an outside benchmark for Hermes.
- **Incident-Arena** (arXiv 2610.00648): 20 incident tasks; no released trajectories to train on.
- **miyad316/sre-agentic-trajectories-devops:** synthetic trajectories, CC-BY-NC, partly paid; not usable for this.

There's no usable public SRE adapter, so if we train, we train our own on our episodes. SREGym is worth a look anyway, as faults and as a benchmark.

## Blocked on / decide by
- Episode records exist (playbook 10 step 8) and at least a few game days have run.
- A replay harness: the scorer's input minus `truth`, scored the same way.
- Decide after the replay eval of `local` and small models, not before.
