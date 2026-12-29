---
name: Node.js 26
description: Runs an arbitrary shell script with Node.js 26, npm, and npx available.
category: languages
inputs:
  script:
    description: The shell script to run. node, npm, and npx are on PATH. Parameterize it by reading a variable the workflow sets under env, or by interpolating a trusted workflow expression into the script text.
    required: true
exec:
  # docker.io/library/node:26.15.1-trixie
  image: docker.io/library/node@sha256:92161bd46fb90ae229ff170d73c37f231bb152f52d2264b72b8ac5d00c760f21
  args:
    - bash
    - -lc
    - 'cd "$WORKFLOW_TASK_STORAGE" && printf %s "$INPUT_SCRIPT" > /tmp/run.sh && exec bash /tmp/run.sh'
---

# Node.js 26

Writes your `script` to a file and executes it with `bash` on the
`node:26-trixie` image, so `node`, `npm`, and `npx` are on `PATH` and you
can run JavaScript/TypeScript build tooling — installs, builds, tests, bundlers,
and codegen. `script` is a **shell** script (not raw JavaScript): call the Node
toolchain from it the way you would in a terminal.

The image is the full one, not slim, so it has `git` for packages that come from
a repository, and the Python and C++ compiler that native addons build with.

Node.js stopped bundling `corepack` in version 25, so it is not on `PATH`
here. Run `pnpm` or `yarn` through `npx` instead, pinning the version your
project expects — for example `npx --yes pnpm@10 install`.

## Parameterizing

This task declares only `script`, so there are no extra args to pass — the
example below passes `script` and nothing else. To feed a value into the script,
either:

- declare it under the task's `env` in the workflow (for example
  `RESULT: ${{ tasks.x.outputs.y }}`) and read it inside the script as a
  variable (`"$RESULT"`), or
- interpolate a **trusted** workflow expression — `${{ inputs.x }}` or
  `${{ tasks.x.outputs.y }}` — into the script text before it runs.

Never interpolate an **untrusted** value into the script text: it is executed
as shell, so an attacker-controlled expression could inject arbitrary commands.
Pass it through `env` instead, where the script reads it as data.

## Inputs

| Input | Required | Default | Description |
|-------|----------|---------|-------------|
| `script` | yes | — | Shell script to run with `node`, `npm`, and `npx` on `PATH`. Parameterize by reading a variable the workflow sets under `env`, or by interpolating a trusted workflow expression. |

## Emitting outputs

Append `key=value` lines to the file at `$WORKFLOW_TASK_OUTPUT` to publish
outputs for downstream tasks (declare them in a task that needs typed outputs;
this generic `node-26` task declares none).

## Compute

**CPU.** No GPU is needed and scheduling it on a GPU compute type wastes money; GPU workloads belong in the `transformers` task (the GPU Python lane).

## Example

The task declares only `script`, so the example passes only `script` and the
script is self-contained — it works in a relative `out/` directory under the
working directory rather than assuming any particular mount. The task starts in its own scratch directory (`$WORKFLOW_TASK_STORAGE`), which is writable and discarded when the task ends.

```yaml
name: Node.js 26 example
compute_type: cpu-4
entry_point: main

blocks:
  main:
    tasks:
      build:
        name: Build web app
        uses: swaleio/node-26
        args:
          script: |
            set -euo pipefail
            mkdir -p out
            cd out
            npm init -y
            node -e "require('fs').writeFileSync('hello.txt', 'built with node ' + process.version)"
            cat hello.txt
```

---

For the workflow syntax these examples use, see the
[workflow definition reference](https://docs.swale.io/reference/workflow-definition-syntax)
in the [Swale documentation](https://docs.swale.io).

Licensed under the [MIT License](https://github.com/swaleio/task-definitions/blob/main/LICENSE).
