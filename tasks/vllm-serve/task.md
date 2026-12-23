---
name: vLLM serve
description: Serves a model through vLLM's OpenAI-compatible API server as a long-lived runner task.
category: machine-learning
inputs:
  model:
    description: Model to serve — a Hugging Face Hub repo id (e.g. meta-llama/Llama-3.1-8B-Instruct) or a full local directory path inside the container (e.g. a directory produced by swaleio/hf-download). A repo id is downloaded from the Hub at startup; a local path skips the download.
    required: true
  port:
    description: TCP port the API server listens on. Defaults to 8000; pass a different value to serve elsewhere, and point every consumer URL at the same port.
    default: "8000"
  token:
    description: Hugging Face access token for gated or private Hub models (pass a secret). Omit for public models or local model directories.
    default: ""
  flags:
    description: Extra vLLM engine and server flags, added after the task's own and split on whitespace (e.g. "--max-model-len 16384 --served-model-name llama"). Omit to run on vLLM's defaults.
    default: ""
exec:
  # docker.io/swaleio/vllm:0.35.0
  image: docker.io/swaleio/vllm@sha256:21170ac70527902dc3afaffc5a911b65e8da6b1af014bd5cfe6e2bb529efed30
  env:
    HF_TOKEN: ${{inputs.token}}
  args:
    - bash
    - -c
    - 'set -f; exec vllm serve --model "$INPUT_MODEL" --port "$INPUT_PORT" $INPUT_FLAGS'
---

# vLLM serve

Starts vLLM's OpenAI-compatible API server (`/v1/chat/completions`,
`/v1/completions`, `/v1/models`) with `vllm serve`. `model` accepts either a
Hugging Face repo id (downloaded from the Hub when the server starts) or a full
local directory path — point it at a directory fetched by `swaleio/hf-download`
to skip the Hub download entirely.

This is a **runner** task: it serves requests indefinitely and never exits on
its own. Its lifetime is bounded by its own `terminate_on` list — the platform
terminates the runner when the tasks listed there complete. A workflow that
starts this task without wiring `terminate_on` never finishes.

## Inputs

| Input | Required | Default | Description |
|-------|----------|---------|-------------|
| `model` | yes | — | Hub repo id (e.g. `meta-llama/Llama-3.1-8B-Instruct`) or a full local model directory path (e.g. `${{env.WORKFLOW_STORAGE}}/llama` from `swaleio/hf-download`). A local path skips the Hub download. |
| `port` | no | `8000` | Port the server listens on. Consumers combine it with the runner's ip-address, so every consumer URL must use the same port. |
| `token` | no | — | HF access token for gated/private Hub models (pass a secret); delivered to the server as `HF_TOKEN` via the definition's `exec.env`. Unneeded for public models or local directories. |
| `flags` | no | — | Extra vLLM engine and server flags, split on whitespace; see [Engine and server flags](#engine-and-server-flags). |

## Outputs

None. Runner tasks are long-lived pods terminated via `terminate_on` and get no
output-tracking sidecar, so this task declares no outputs. Consumers read the
server's responses over HTTP instead.

## Compute

**GPU required.** Rough VRAM guidance for bf16/fp16 weights plus KV cache:
7–8B models want a 24 GB-class GPU, 13B-class models want 40 GB, and a
70B-class model is about 140 GB in bf16. vLLM puts the model on one GPU unless
`--tensor-parallel-size` in `flags` spreads it over several, which needs a
compute type with that many. The workflow selects the
[compute type](https://docs.swale.io/explanation/core-concepts#compute-types)
via `compute_type`; on a CPU compute type the task does not fail at submission
— it fails at runtime with CUDA errors when vLLM finds no GPU.

## Runner lifecycle and consumers

- **Termination**: the runner's own `terminate_on` lists its consumers. When
  every task in that list completes, the platform terminates the runner. List
  the last task(s) that talk to the server.
- **Address**: consumers reach the server at `${{tasks.<id>.ip-address}}` on
  the server's port — `8000` unless the step passed `port`. Every consumer URL
  must use that same port.
- **Ordering**: every consumer MUST list the runner in its own `start_on` —
  the address only exists once the runner task has started.
- **Readiness**: the address is available at pod start, which is *before* the
  server is ready — vLLM still has to download/load weights and warm up, which
  can take minutes for large models. Consumers must poll readiness first:
  `GET /health` returns `200` once the server is ready. vLLM refuses
  connections until then. Poll it with `swaleio/http-request`, setting
  `retry: "360"` and `retry_delay: "5"` as the example does: a check every 5
  seconds for up to 30 minutes. Its defaults give up after about 7 seconds.
  Raise `retry` for a model that takes longer to download and load.

## Gated models

Pass a Hub access token through the `token` input — the definition's `exec.env`
delivers it to the server as `HF_TOKEN` (an omitted token resolves to an empty
value, which the Hugging Face stack treats as no token). Alternatively, fetch
the gated model with `swaleio/hf-download` and pass the local directory as
`model` — then the server never touches the Hub at all.

## Engine and server flags

`flags` adds vLLM flags after the task's own, so the task runs
`vllm serve --model <model> --port <port> <flags>`. Use it for a model whose
vLLM recipe starts the server with flags, to tune the engine, for example with
`--max-model-len` or `--gpu-memory-utilization`, or to change what the server
calls the model. Without it, the server runs on vLLM's defaults.

- The value is split on whitespace (spaces, tabs and newlines) and goes through
  no other shell processing, so quotes and wildcards reach vLLM as typed. Write
  a JSON value without spaces (`--limit-mm-per-prompt {"image":2}`) or in
  vLLM's dotted form (`--limit-mm-per-prompt.image 2`).
- Set the model and the port through their inputs, not as flags.
- A recipe's flags can name something the task's vLLM version no longer has,
  so check them against that version: the task's version is the vLLM version
  it runs.

A model served from a local directory is named by its path. To give it a
shorter name, pass `--served-model-name`, and use that name as the `model` field
of each request:

```yaml
      serve:
        name: Serve model
        uses: swaleio/vllm-serve
        compute_type: a100-1
        start_on: [weights]
        terminate_on: [generate]
        args:
          model: ${{tasks.weights.outputs.path}}
          flags: "--served-model-name llama"
```

## Example

Download weights, serve them, wait for readiness, run one OpenAI-compatible
chat completion, and let the completion's finish terminate the server. The
`serve` step leaves `port` unset, so the server listens on the default `8000` —
the port every consumer URL below targets. Note that when `model` is a local
directory, the served model name defaults to that path — the consumer's request
body uses it as the `model` field.

```yaml
name: vLLM serve example
compute_type: cpu-4
entry_point: main

blocks:
  main:
    tasks:
      weights:
        name: Fetch weights
        uses: swaleio/hf-download
        args:
          repo: meta-llama/Llama-3.1-8B-Instruct
          include: "*.safetensors,*.json,tokenizer.*"
          dest: ${{env.WORKFLOW_STORAGE}}/llama
          token: ${{secrets.hf_token}}

      serve:
        name: Serve model
        uses: swaleio/vllm-serve
        compute_type: a100-1   # any GPU compute type whose VRAM fits the model
        start_on: [weights]
        terminate_on: [generate]   # the runner is terminated when its consumers complete
        args:
          model: ${{tasks.weights.outputs.path}}

      wait_ready:
        name: Wait for server
        uses: swaleio/http-request
        start_on: [serve]
        args:
          url: http://${{tasks.serve.ip-address}}:8000/health
          expected_status: "200"
          retry: "360"
          retry_delay: "5"

      generate:
        name: Chat completion
        uses: swaleio/http-request
        start_on: [wait_ready]
        args:
          url: http://${{tasks.serve.ip-address}}:8000/v1/chat/completions
          method: POST
          headers: |
            Content-Type: application/json
          body: '{"model":"${{env.WORKFLOW_STORAGE}}/llama","messages":[{"role":"user","content":"Say hello."}]}'
          expected_status: "200"
          response_path: ${{env.WORKFLOW_STORAGE}}/completion.json
```

The `serve` runner's `terminate_on: [generate]` ends the server — and with it
the workflow — once `generate` completes.

Later tasks read the completion at `${{env.WORKFLOW_STORAGE}}/completion.json` (or via
`${{tasks.generate.outputs.body_file}}`).

---

For the workflow syntax these examples use, see the
[workflow definition reference](https://docs.swale.io/reference/workflow-definition-syntax)
in the [Swale documentation](https://docs.swale.io).

Licensed under the [MIT License](https://github.com/swaleio/task-definitions/blob/main/LICENSE).
