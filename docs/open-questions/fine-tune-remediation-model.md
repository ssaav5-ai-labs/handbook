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

## Blocked on / decide by
- Episode records exist (playbook 10 step 8) and at least a few game days have run.
- A replay harness: the scorer's input minus `truth`, scored the same way.
- Decide after the replay eval of `local` and small models, not before.
