---
name: .NET 10
description: Runs an arbitrary shell script with the .NET 10 SDK available, for build, test, and publish flows.
category: languages
inputs:
  script:
    description: The shell script to run. The dotnet CLI is on PATH. Parameterize it by reading a variable the workflow sets under env, or by interpolating a trusted workflow expression into the script text.
    required: true
exec:
  # mcr.microsoft.com/dotnet/sdk:10.0.405
  image: mcr.microsoft.com/dotnet/sdk@sha256:aff8e56307cc2389d1b07d60a2d9512402361d445be6e24630e1edf89ae50bcd
  args:
    - bash
    - -lc
    - 'cd "$WORKFLOW_TASK_STORAGE" && printf %s "$INPUT_SCRIPT" > /tmp/run.sh && exec bash /tmp/run.sh'
---

# .NET 10

Writes your `script` to a file and executes it with `bash` inside the
`mcr.microsoft.com/dotnet/sdk:10.0` image, so the full .NET SDK — `dotnet build`,
`dotnet test`, `dotnet publish`, `dotnet pack`, NuGet restore — is on `PATH`.
Shebangs, `set -euo pipefail`, multi-line scripts, and error line numbers all
behave exactly as they do in a normal shell.

To quiet the CLI, set `DOTNET_CLI_TELEMETRY_OPTOUT=1` and `DOTNET_NOLOGO=1`
in-script.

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
| `script` | yes | — | Shell script to run with the .NET SDK on `PATH`. Parameterize by reading a variable the workflow sets under `env`, or by interpolating a trusted workflow expression. |

## Compute

**CPU.** No GPU is needed and scheduling it on a GPU compute type wastes money; GPU workloads belong in the `transformers` task (the GPU Python lane).

## Example

The task declares only `script`, so the example passes only `script` and the
script is self-contained — it scaffolds and builds under a relative `out/`
directory rather than assuming any particular mount. The task starts in its own scratch directory (`$WORKFLOW_TASK_STORAGE`), which is writable and discarded when the task ends.

```yaml
name: Dotnet 10 example
compute_type: cpu-4
entry_point: main

blocks:
  main:
    tasks:
      test:
        name: Build and test
        uses: swaleio/dotnet-10
        args:
          script: |
            set -euo pipefail
            export DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1
            dotnet new console -o out/app
            dotnet build out/app --configuration Release
```

## Emitting outputs

Append `key=value` lines to the file at `$WORKFLOW_TASK_OUTPUT` to publish
outputs for downstream tasks (declare them in a task that needs typed outputs;
this generic `dotnet-10` task declares none). Share build artifacts by writing them
somewhere a later task reads — the working directory for this task alone, or the
shared workspace (`$WORKFLOW_STORAGE` in the container) when another task must
pick them up.

---

For the workflow syntax these examples use, see the
[workflow definition reference](https://docs.swale.io/reference/workflow-definition-syntax)
in the [Swale documentation](https://docs.swale.io).

Licensed under the [MIT License](https://github.com/swaleio/task-definitions/blob/main/LICENSE).
