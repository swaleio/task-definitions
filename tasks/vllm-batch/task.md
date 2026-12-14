---
name: vLLM batch inference
description: Runs offline batch inference with vLLM over an OpenAI-batch-format JSONL request file.
category: machine-learning
inputs:
  input_file:
    description: Absolute path inside the container of the OpenAI-batch-format JSONL request file. Point it at the mounted workspace (e.g. ${{env.WORKFLOW_STORAGE}}/batch/requests.jsonl) where an earlier task wrote it, or any other container-local path.
    required: true
  output_file:
    description: Absolute path inside the container. Point it at the mounted workspace (e.g. ${{env.WORKFLOW_STORAGE}}/batch/results.jsonl) to share the results with later tasks, or any other container-local path.
    required: true
  model:
    description: The model to load — a Hugging Face repo id (e.g. Qwen/Qwen2.5-7B-Instruct) or the full path of a local model directory such as one fetched by hf-download.
    required: true
  token:
    description: Hugging Face access token for gated or private models (pass a secret). Omit for public models and local model directories.
    default: ""
  flags:
    description: Extra vLLM engine flags, added after the task's own and split on whitespace (e.g. "--max-model-len 16384 --trust-remote-code"). Omit to run the engine on vLLM's defaults.
    default: ""
exec:
  # docker.io/swaleio/vllm:0.34.0
  image: docker.io/swaleio/vllm@sha256:5f8478afb521dafcb5d2255e9c4bd742fd34322ee5a6da29094e65cce673fbbb
  env:
    HF_TOKEN: ${{inputs.token}}
  args:
    - bash
    - -c
    - 'set -f; exec vllm run-batch -i "$INPUT_INPUT_FILE" -o "$INPUT_OUTPUT_FILE" --model "$INPUT_MODEL" $INPUT_FLAGS'
---

# vLLM batch inference

Runs `vllm run-batch`: offline, high-throughput inference without standing up a
server. `input_file` is a JSONL file in the OpenAI batch format — one request
per line:

```json
{"custom_id": "req-1", "method": "POST", "url": "/v1/chat/completions", "body": {"model": "${{env.WORKFLOW_STORAGE}}/qwen", "messages": [{"role": "user", "content": "Hello!"}]}}
```

Each request's `body.model` must match the `model` value the engine was started
with. Results are written to `output_file` as one JSONL line per request,
tagged with the same `custom_id` (output order is not guaranteed).

## Inputs

| Input | Required | Default | Description |
|-------|----------|---------|-------------|
| `input_file` | yes | — | Absolute path of the OpenAI-batch-format JSONL request file — typically a workspace path (e.g. `${{env.WORKFLOW_STORAGE}}/batch/requests.jsonl`) an earlier task wrote. |
| `output_file` | yes | — | Absolute path the results JSONL is written to. Point it at the mounted workspace (e.g. `${{env.WORKFLOW_STORAGE}}/batch/results.jsonl`) to share it with later tasks. |
| `model` | yes | — | Hugging Face repo id, or the full path of a local model directory. |
| `token` | no | — | HF access token for gated/private models (pass a secret). |
| `flags` | no | — | Extra vLLM engine flags, split on whitespace; see [Engine flags](#engine-flags). |

## Outputs

None. The results land at `output_file` — pass a workspace path so downstream
tasks can read them; the task emits no output keys.

## Compute

**GPU required.** The GPU's VRAM must fit the model: roughly 2 GB per billion
parameters for bf16 weights, plus headroom for the KV cache (vLLM preallocates
most of the remaining VRAM), so a 7–8B model wants a 24 GB+ GPU. vLLM puts
the model on one GPU unless `--tensor-parallel-size` in `flags` spreads it
over several, which needs a compute type with that many. The workflow selects
the [compute type](https://docs.swale.io/explanation/core-concepts#compute-types)
via `compute_type`; on a CPU compute type the task fails at runtime with CUDA
errors.

## Reusing downloaded weights

`model` accepts the full path of a local model directory. Point it at the
output of an `hf-download` task (e.g. `${{tasks.<id>.outputs.path}}`) to avoid
re-downloading multi-gigabyte weights from the Hub on every run — the engine
loads straight from the workspace.

## Gated and private models

When `model` is a gated or private Hub repo id, pass a Hugging Face access
token via `token` (as a secret) — the definition's `exec.env` delivers it to
the engine as `HF_TOKEN` (an omitted token resolves to an empty value, which
the Hugging Face stack treats as no token).

## Engine flags

`flags` adds vLLM engine flags after the task's own, so the task runs
`vllm run-batch -i <input_file> -o <output_file> --model <model> <flags>`. Use
it for a model whose vLLM recipe starts the engine with flags, or to tune the
engine, for example with `--max-model-len` or `--gpu-memory-utilization`.
Without it, the engine runs on vLLM's defaults.

- The value is split on whitespace (spaces, tabs and newlines) and goes through
  no other shell processing, so quotes and wildcards reach vLLM as typed. Write
  a JSON value without spaces (`--limit-mm-per-prompt {"image":2}`) or in
  vLLM's dotted form (`--limit-mm-per-prompt.image 2`).
- Set the request file, the results file and the model through their inputs,
  not as flags.
- A recipe's flags can name something the task's vLLM version no longer has,
  so check them against that version: the task's version is the vLLM version
  it runs.

vLLM loads a `file://` image only from under the directory that
`--allowed-local-media-path` names. To send page images that an earlier task
wrote to `${{env.WORKFLOW_STORAGE}}/pages`, point each request at its file:

```json
{"custom_id": "page-1", "method": "POST", "url": "/v1/chat/completions", "body": {"model": "Qwen/Qwen3-VL-2B-Instruct", "messages": [{"role": "user", "content": [{"type": "image_url", "image_url": {"url": "file://${{env.WORKFLOW_STORAGE}}/pages/page-1.png"}}, {"type": "text", "text": "Transcribe this page as Markdown."}]}]}}
```

and pass the directory in `flags`:

```yaml
      transcribe:
        name: Transcribe pages
        uses: swaleio/vllm-batch
        compute_type: a100-1
        args:
          model: Qwen/Qwen3-VL-2B-Instruct
          input_file: ${{env.WORKFLOW_STORAGE}}/pages/requests.jsonl
          output_file: ${{env.WORKFLOW_STORAGE}}/pages/results.jsonl
          flags: "--allowed-local-media-path ${{env.WORKFLOW_STORAGE}}/pages"
```

## Example

```yaml
name: vLLM batch inference example
compute_type: cpu-4
entry_point: main

blocks:
  main:
    tasks:
      weights:
        name: Fetch weights
        uses: swaleio/hf-download
        args:
          repo: Qwen/Qwen2.5-7B-Instruct
          include: "*.safetensors,*.json,tokenizer.*"
          dest: ${{env.WORKFLOW_STORAGE}}/qwen
      requests:
        name: Write batch requests
        uses: swaleio/bash
        args:
          script: |
            set -euo pipefail
            mkdir -p ${{env.WORKFLOW_STORAGE}}/batch
            cat > ${{env.WORKFLOW_STORAGE}}/batch/requests.jsonl <<'EOF'
            {"custom_id":"req-1","method":"POST","url":"/v1/chat/completions","body":{"model":"${{env.WORKFLOW_STORAGE}}/qwen","messages":[{"role":"user","content":"Summarize what vLLM does in one sentence."}]}}
            {"custom_id":"req-2","method":"POST","url":"/v1/chat/completions","body":{"model":"${{env.WORKFLOW_STORAGE}}/qwen","messages":[{"role":"user","content":"Name three uses of batch inference."}]}}
            EOF
      batch:
        name: Batch inference
        uses: swaleio/vllm-batch
        start_on:
          - weights
          - requests
        compute_type: a100-1   # any GPU compute type whose VRAM fits the model
        args:
          model: ${{tasks.weights.outputs.path}}
          input_file: ${{env.WORKFLOW_STORAGE}}/batch/requests.jsonl
          output_file: ${{env.WORKFLOW_STORAGE}}/batch/results.jsonl
```

Each request's `body.model` matches the engine's `model` value — here the local
directory the `weights` task downloaded to, so nothing is re-fetched from the
Hub. Later tasks read the results at `${{env.WORKFLOW_STORAGE}}/batch/results.jsonl`.

---

For the workflow syntax these examples use, see the
[workflow definition reference](https://docs.swale.io/reference/workflow-definition-syntax)
in the [Swale documentation](https://docs.swale.io).

Licensed under the [MIT License](https://github.com/swaleio/task-definitions/blob/main/LICENSE).
