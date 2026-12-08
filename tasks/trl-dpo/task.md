---
name: TRL DPO
description: Aligns a language model to preference pairs with TRL DPO (direct preference optimization).
category: machine-learning
inputs:
  config:
    description: Absolute path inside the container to the TRL DPO YAML config. Point it at the mounted workspace (e.g. ${{env.WORKFLOW_STORAGE}}/dpo.yaml) so an earlier task can write it there, or any other container-local path.
    required: true
  token:
    description: Hugging Face access token for gated or private models and datasets (pass a secret). Delivered as HF_TOKEN via the definition's exec.env; omit for public repos.
    default: ""
exec:
  # docker.io/swaleio/trl:1.19.0-r2
  image: docker.io/swaleio/trl@sha256:0dd5f1c0bec6e06ffb2476478988f99c4bf5756f608ae757461f7735413b45be
  env:
    HF_TOKEN: ${{inputs.token}}
  args:
    - trl
    - dpo
    - "--config"
    - ${{inputs.config}}
---

# TRL DPO

Runs `trl dpo --config <config>`: direct preference optimization with
[TRL](https://huggingface.co/docs/trl)'s `DPOTrainer`. DPO trains a model to
prefer the chosen answer of each pair over the rejected one, without training a
separate reward model first. Everything about the run lives in the YAML file at
`config`: the model, the dataset, PEFT/LoRA settings, precision, batch sizes,
and where the result lands. Any key of TRL's `DPOConfig`, `ModelConfig` and
script arguments can go in it; a key the trainer does not know stops the run
before it loads anything.

## Inputs

| Input | Required | Default | Description |
|-------|----------|---------|-------------|
| `config` | yes | — | Absolute path to the TRL DPO YAML config inside the container. Point it at the mounted workspace (e.g. `${{env.WORKFLOW_STORAGE}}/dpo.yaml`) so an earlier task can write it there. |
| `token` | no | — | HF access token for gated/private models and datasets (pass a secret). Delivered to the trainer as `HF_TOKEN` via the definition's `exec.env` (an omitted token resolves to an empty value, which the Hugging Face stack treats as no token); it is never placed on the command line. |

## Dataset

A preference dataset: each row holds a `chosen` and a `rejected` answer to the
same prompt, as plain text or as chat messages. A `prompt` column is optional:
without it, TRL takes the turns the two answers share as the prompt. Name a Hub
dataset with `dataset_name`, or list one or more under `datasets`, where
`columns` keeps only the columns you name and `data_files` reads JSON, CSV or
Parquet files an earlier task wrote to the workspace.

## Where the model lands

This task declares **no outputs**: the trained model, or the LoRA adapter when
the config sets `use_peft: true`, is written to the config's `output_dir`. Set
`output_dir` to a path on the mounted workspace that you choose (e.g.
`${{env.WORKFLOW_STORAGE}}/dpo-out`) so later tasks can read it from there. To
publish it, use `swaleio/swale-push` (the platform's own store) or
`swaleio/hf-upload` for the Hugging Face Hub.

## Compute

**GPU required.** DPO also scores every pair with a frozen reference model.
With LoRA the reference is the base model with the adapter switched off, so
a 0.5–8B model fits on a 24 GB-class GPU; a full fine-tune keeps a second copy
of the model and wants 80 GB-class hardware from about 3B parameters. The
workflow selects the compute type via `compute_type`; on a CPU compute type the
task fails at runtime with CUDA errors.

## Example

A `bash` task writes the config onto the shared workspace, then `trl-dpo`
consumes it. `columns` keeps the `chosen` and `rejected` conversations of
[HuggingFaceH4/ultrafeedback_binarized](https://huggingface.co/datasets/HuggingFaceH4/ultrafeedback_binarized)
(MIT), whose separate `prompt` column is plain text; TRL then takes the user
turn both conversations share as the prompt.

```yaml
name: TRL DPO example
compute_type: cpu-4
entry_point: main

blocks:
  main:
    tasks:
      write_config:
        name: Write config
        uses: swaleio/bash
        args:
          script: |
            cat > ${{env.WORKFLOW_STORAGE}}/dpo.yaml <<'EOF'
            model_name_or_path: Qwen/Qwen2.5-0.5B-Instruct
            datasets:
              - path: HuggingFaceH4/ultrafeedback_binarized
                split: train_prefs
                columns: [chosen, rejected]
            learning_rate: 5.0e-6
            num_train_epochs: 1
            per_device_train_batch_size: 4
            gradient_accumulation_steps: 4
            max_length: 1024
            bf16: true
            use_peft: true
            lora_r: 16
            lora_alpha: 32
            report_to: none
            output_dir: ${{env.WORKFLOW_STORAGE}}/dpo-out
            EOF
      train:
        name: Train
        uses: swaleio/trl-dpo
        compute_type: a100-1   # any GPU compute type — see Compute above
        start_on:
          - write_config
        args:
          config: ${{env.WORKFLOW_STORAGE}}/dpo.yaml
          token: ${{secrets.hf_token}}
```

Downstream tasks read the LoRA adapter at `${{env.WORKFLOW_STORAGE}}/dpo-out`,
the `output_dir` the config chose.

---

For the workflow syntax these examples use, see the
[workflow definition reference](https://docs.swale.io/reference/workflow-definition-syntax)
in the [Swale documentation](https://docs.swale.io).

Licensed under the [MIT License](https://github.com/swaleio/task-definitions/blob/main/LICENSE).
