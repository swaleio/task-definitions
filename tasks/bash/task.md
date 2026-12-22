---
name: Bash
description: Runs an arbitrary Bash script. The escape hatch for anything without a dedicated task.
category: languages
inputs:
  script:
    description: The Bash script to run. Parameterize it by reading a variable the workflow sets under env, or by interpolating a trusted workflow expression into the script text.
    required: true
exec:
  # docker.io/swaleio/bash:5.2.37-r1
  image: docker.io/swaleio/bash@sha256:96c22d2d84aee8650d7108b29b93bd9209279dbfad3acf680d05bda103e2f028
  args:
    - bash
    - -lc
    - 'cd "$WORKFLOW_TASK_STORAGE" && printf %s "$INPUT_SCRIPT" > /tmp/run.sh && exec bash /tmp/run.sh'
---

# Bash

Writes your `script` to a file and executes it with `bash`, so shebangs,
`set -euo pipefail`, multi-line scripts, and error line numbers all behave
exactly as they do in a normal shell.

## Compute

**CPU.** No GPU is needed and scheduling it on a GPU compute type wastes money; GPU workloads belong in the `transformers` task (the GPU Python lane).

## Example

The task declares only `script`, so the example passes only `script` and the
script is self-contained — it writes to a relative `out/` directory under the
working directory rather than assuming any particular mount. The task starts in its own scratch directory (`$WORKFLOW_TASK_STORAGE`), which is writable and discarded when the task ends.

```yaml
name: Bash example
compute_type: cpu-4
entry_point: main

blocks:
  main:
    tasks:
      build:
        name: Build
        uses: swaleio/bash
        args:
          script: |
            set -euo pipefail
            mkdir -p out
            echo "$(date -u) build ok" > out/build.log
            cat out/build.log
```

## Parameterizing

This task declares only `script`, so there are no extra args to pass — the
example passes `script` and nothing else. To feed a value into the script,
either:

- declare it under the task's `env` in the workflow (for example
  `RESULT: ${{ tasks.x.outputs.y }}`) and read it inside the script as a
  variable (`"$RESULT"`), or
- interpolate a **trusted** workflow expression — `${{ inputs.x }}` or
  `${{ tasks.x.outputs.y }}` — into the script text before it runs.

Never interpolate an **untrusted** value into the script text: it is executed
as shell, so an attacker-controlled expression could inject arbitrary commands.
Pass it through `env` instead, where the script reads it as data.

## Emitting outputs

Append `key=value` lines to the file at `$WORKFLOW_TASK_OUTPUT` to publish
outputs for downstream tasks (declare them in a task that needs typed outputs;
this generic `bash` task declares none).

---

For the workflow syntax these examples use, see the
[workflow definition reference](https://docs.swale.io/reference/workflow-definition-syntax)
in the [Swale documentation](https://docs.swale.io).

Licensed under the [MIT License](https://github.com/swaleio/task-definitions/blob/main/LICENSE).
