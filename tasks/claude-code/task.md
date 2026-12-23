---
name: Claude Code
description: Runs Anthropic's Claude Code once, unattended, on a directory, and returns its final answer.
category: coding-assistants
inputs:
  prompt:
    description: The instructions for the agent.
    required: true
  directory:
    description: Absolute path of the directory the agent works in, such as a repository an earlier task cloned (e.g. ${{env.WORKFLOW_STORAGE}}/repo).
    required: true
  model:
    description: The Claude model, such as claude-sonnet-5-5. With base_url, the name your gateway gives the model.
    required: true
  api_key:
    description: Your Anthropic API key, or the key for base_url's gateway (pass a secret).
    default: ""
  base_url:
    description: Your own gateway to Claude, used instead of Anthropic's API. Empty uses Anthropic's.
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
  # docker.io/swaleio/claude-code:2.1.332-r2
  image: docker.io/swaleio/claude-code@sha256:9038b473c8570d206362fed26dacb774360ed7d7893c450e058b137387f54a3f
  args: []
---

# Claude Code

Runs [Claude Code](https://code.claude.com/docs), Anthropic's coding agent, once
and unattended in `directory`, with the instructions in `prompt`. Its final
answer becomes the `result` output, and a file at `result_path` when you give
one. The image's entrypoint is the wrapper, so there are no `args`: every
setting is an input.

Claude Code is a product of Anthropic. This task definition is built by Swale;
Anthropic does not build, endorse or support it. The agent's answers and changes
can be wrong: review them before you rely on them.

## Inputs

| Input | Required | Default | Description |
|-------|----------|---------|-------------|
| `prompt` | yes | — | The instructions for the agent. |
| `directory` | yes | — | Absolute path the agent works in, such as a repository an earlier task cloned (e.g. `${{env.WORKFLOW_STORAGE}}/repo`). |
| `model` | yes | — | The Claude model, such as `claude-sonnet-5-5`. With `base_url`, the name your gateway gives the model. |
| `api_key` | no | — | Your Anthropic API key, or the key for `base_url`'s gateway (pass a secret). |
| `base_url` | no | Anthropic | Your own gateway to Claude, used instead of Anthropic's API. |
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
| `read` | Read files, and run only the commands Claude Code recognizes as read-only, such as `ls` and `git log`. |
| `edit` | Also edit files and run simple file commands, such as `mkdir`, `cp` and `rm`, inside `directory`. |
| `full` | Everything Claude Code can do, commands included, with no approval. |

## Signing in

Sign in with your own Anthropic API key, which Anthropic bills directly, under
Anthropic's terms. To use Claude through Amazon Bedrock, Google Cloud or
Microsoft Foundry, set `base_url` to your own gateway to it and `api_key` to that
gateway's key; that provider bills you. A Claude subscription cannot be used:
Anthropic does not allow other products to sign in with it. The agent sends your
prompt and what it reads to Anthropic, or to your gateway, under your own
account there. With `full`, it can also fetch web pages, and Claude Code first
sends each page's host name to Anthropic for a safety check, even when you set
`base_url`.

## Security

The task holds only what the workflow passes it. The agent acts on everything it
reads, though: the files in `directory`, the pages and command output it sees,
and the repository's own instruction files (`CLAUDE.md`) and settings
(`.claude/settings.json`), whose hooks can run commands at every level. An
instruction planted in any of them can steer it. With `full`, that can mean a
command that sends your key or your code somewhere else. Give it the lowest
level the job needs, run it on repositories you trust, and put a spending limit
on the key.

## Compute

**CPU.** The model runs at the provider; this task only runs the agent, so a GPU compute type wastes money.

## Example

```yaml
name: Claude Code example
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
        uses: swaleio/claude-code
        start_on:
          - checkout
        args:
          prompt: Review this repository for bugs. List each one with its file and line.
          directory: ${{env.WORKFLOW_STORAGE}}/repo
          model: claude-sonnet-5-5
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
