---
name: OpenCode
description: Runs OpenCode once, unattended, on a directory, and returns its final answer.
category: coding-assistants
inputs:
  prompt:
    description: The instructions for the agent.
    required: true
  directory:
    description: Absolute path of the directory the agent works in, such as a repository an earlier task cloned (e.g. ${{env.WORKFLOW_STORAGE}}/repo).
    required: true
  model:
    description: The model as provider/model, such as anthropic/claude-sonnet-5-5. With base_url, the name that server gives the model.
    required: true
  api_key:
    description: Your key for the model's provider (pass a secret), or for base_url's server. The provider bills it directly.
    default: ""
  base_url:
    description: A server that speaks OpenAI's chat completions API, such as a model an earlier task serves. Empty uses the provider that model names.
    default: ""
  permission:
    description: What the agent may do with nobody there to approve it (read, edit or full). See Permissions.
    default: edit
  result_path:
    description: Path of a file to also write the final answer to. Empty writes none.
    default: ""
  max_minutes:
    description: Minutes after which the run stops and the task fails.
    default: "60"
outputs:
  result:
    description: The agent's final answer, as a JSON string.
exec:
  # docker.io/swaleio/opencode:2.4.6-r1
  image: docker.io/swaleio/opencode@sha256:1a189ac125c0474b2adcad773ec8e557e133769a537683da8473ebc9f521dd09
  args: []
---

# OpenCode

Runs [OpenCode](https://opencode.ai/docs), the open-source coding agent, once
and unattended in `directory`, with the instructions in `prompt`. Its final
answer becomes the `result` output, and a file at `result_path` when you give
one. The image's entrypoint is the wrapper, so there are no `args`: every
setting is an input.

OpenCode is a product of Anomaly. This task definition is built by Swale;
Anomaly does not build, endorse or support it. The agent's answers and changes
can be wrong: review them before you rely on them.

## Inputs

| Input | Required | Default | Description |
|-------|----------|---------|-------------|
| `prompt` | yes | — | The instructions for the agent. |
| `directory` | yes | — | Absolute path the agent works in, such as a repository an earlier task cloned (e.g. `${{env.WORKFLOW_STORAGE}}/repo`). |
| `model` | yes | — | The model as `provider/model`, such as `anthropic/claude-sonnet-5-5`. With `base_url`, the name that server gives the model. |
| `api_key` | no | — | Your key for the model's provider, or for `base_url`'s server (pass a secret). |
| `base_url` | no | the provider | A server that speaks OpenAI's chat completions API. |
| `permission` | no | `edit` | `read`, `edit` or `full`. See [Permissions](#permissions). |
| `result_path` | no | — | Path of a file to also write the final answer to. |
| `max_minutes` | no | `60` | Minutes after which the run stops and the task fails. |

## Outputs

| Output | Description |
|--------|-------------|
| `result` | The agent's final answer, as a JSON string. Read it with `fromJSON(tasks.<id>.outputs.result)`. |

## Permissions

Nobody is there to approve what the agent wants to do, so `permission` says up
front what it may do. Anything else it asks for is refused.

| `permission` | What the agent can do |
|--------------|-----------------------|
| `read` | Read files. No edits, no commands. |
| `edit` | Also edit files. No commands. |
| `full` | Everything OpenCode can do, commands included, with no approval. |

## Signing in

Sign in with your own key for the provider `model` names, which that provider
bills directly. `model` must name its provider: without one, OpenCode would fall
back to a model its own vendor picks. The agent sends your prompt and what it
reads to the model's provider, or to `base_url`'s server, under your own account
there.

## Security

The task holds only what the workflow passes it. The agent acts on everything it
reads, though: the files in `directory`, the pages and command output it sees,
and the repository's own instruction files (`AGENTS.md`) and configuration
(`opencode.json`). An instruction planted in any of them can steer it. With
`full`, that can mean a command that sends your key or your code somewhere else.
Give it the lowest level the job needs, run it on repositories you trust, and
put a spending limit on the key.

## Compute

**CPU.** The model runs at the provider or at `base_url`; this task only runs the agent, so a GPU compute type wastes money.

## Example

```yaml
name: OpenCode example
compute_type: cpu-4
entry_point: main

blocks:
  main:
    tasks:
      checkout:
        name: Checkout
        uses: swaleio/git-clone
        args:
          repository_url: https://github.com/acme/app.git
          dest: ${{env.WORKFLOW_STORAGE}}/repo
      review:
        name: Review the code
        uses: swaleio/opencode
        start_on:
          - checkout
        args:
          prompt: Review this repository for bugs. List each one with its file and line.
          directory: ${{env.WORKFLOW_STORAGE}}/repo
          model: anthropic/claude-sonnet-5-5
          api_key: ${{secrets.anthropic_api_key}}
          permission: read
          result_path: ${{env.WORKFLOW_STORAGE}}/review.md
```

The review is in `${{env.WORKFLOW_STORAGE}}/review.md` for later tasks, and in
`${{tasks.review.outputs.result}}`.

---

For the workflow syntax these examples use, see the
[workflow definition reference](https://docs.swale.io/reference/workflow-definition-syntax)
in the [Swale documentation](https://docs.swale.io).

Licensed under the [MIT License](https://github.com/swaleio/task-definitions/blob/main/LICENSE).
