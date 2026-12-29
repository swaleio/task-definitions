---
name: Node.js 24
description: Runs an arbitrary shell script with Node.js 24, npm, npx, and corepack available.
category: languages
inputs:
  script:
    description: The shell script to run. node, npm, and npx are on PATH. Parameterize it by reading a variable the workflow sets under env, or by interpolating a trusted workflow expression into the script text.
    required: true
exec:
  # docker.io/library/node:24.24.0-trixie
  image: docker.io/library/node@sha256:d1ad65ef0c4244223de9fb5fb5752cf756231585484fd1de67e1d66e156ca4c5
  args:
    - bash
    - -lc
    - 'cd "$WORKFLOW_TASK_STORAGE" && printf %s "$INPUT_SCRIPT" > /tmp/run.sh && exec bash /tmp/run.sh'
---

# Node.js 24

Writes your `script` to a file and executes it with `bash` on the
`node:24-trixie` image, so `node`, `npm`, and `npx` are on `PATH` and you
can run JavaScript/TypeScript build tooling — installs, builds, tests, bundlers,
and codegen. `script` is a **shell** script (not raw JavaScript): call the Node
toolchain from it the way you would in a terminal.

The image is the full one, not slim, so it has `git` for packages that come from
a repository, and the Python and C++ compiler that native addons build with.

`corepack` is bundled, so `pnpm` and `yarn` are available too. Call them
through it — `corepack pnpm install` — rather than running `corepack enable`,
which writes its shims into the image's read-only `/usr/local/bin` and fails.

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
| `script` | yes | — | Shell script to run with `node`/`npm`/`npx` (and `corepack`) on `PATH`. Parameterize by reading a variable the workflow sets under `env`, or by interpolating a trusted workflow expression. |

## Emitting outputs

Append `key=value` lines to the file at `$WORKFLOW_TASK_OUTPUT` to publish
outputs for downstream tasks (declare them in a task that needs typed outputs;
this generic `node-24` task declares none).

## Compute

**CPU.** No GPU is needed and scheduling it on a GPU compute type wastes money; GPU workloads belong in the `transformers` task (the GPU Python lane).

## Example

The task declares only `script`, so the example passes only `script` and the
script is self-contained — it works in a relative `out/` directory under the
working directory rather than assuming any particular mount. The task starts in its own scratch directory (`$WORKFLOW_TASK_STORAGE`), which is writable and discarded when the task ends.

```yaml
name: Node.js 24 example
compute_type: cpu-4
entry_point: main

blocks:
  main:
    tasks:
      build:
        name: Build web app
        uses: swaleio/node-24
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
