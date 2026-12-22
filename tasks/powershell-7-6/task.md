---
name: PowerShell 7.6
description: Runs an arbitrary PowerShell 7.6 (pwsh) script. The escape hatch for anything without a task.
category: languages
inputs:
  script:
    description: The PowerShell script to run. Parameterize it by reading a variable the workflow sets under env (with $env), or by interpolating a trusted workflow expression into the script text.
    required: true
exec:
  # docker.io/swaleio/powershell-7-6:7.6.11-r1
  image: docker.io/swaleio/powershell-7-6@sha256:b7f74e536c8924142ad419d426fbe411ddda417e9862abdcf1c2870c6b7cc2f3
  args:
    - pwsh
    - -NoLogo
    - -NonInteractive
    - -Command
    - 'Set-Location $env:WORKFLOW_TASK_STORAGE; $s=$env:INPUT_SCRIPT; Set-Content -Path /tmp/run.ps1 -Value $s; pwsh -File /tmp/run.ps1'
---

# PowerShell 7.6

Writes your `script` to `/tmp/run.ps1` and executes it with `pwsh`, so
`$ErrorActionPreference`, multi-line pipelines, functions, and error records all
behave exactly as they do in a normal PowerShell session. Runs on
PowerShell 7.6 LTS, installed from Microsoft's Debian 13 package, non-interactively
(`-NonInteractive`, no TTY).

## Parameterizing

This task declares only `script`, so there are no extra args to pass — the
example below passes `script` and nothing else. To feed a value into the script,
either:

- declare it under the task's `env` in the workflow (for example
  `RESULT: ${{ tasks.x.outputs.y }}`) and read it inside the script as a
  variable (`$env:RESULT`), or
- interpolate a **trusted** workflow expression — `${{ inputs.x }}` or
  `${{ tasks.x.outputs.y }}` — into the script text before it runs.

Never interpolate an **untrusted** value into the script text: it is executed
as PowerShell, so an attacker-controlled expression could inject arbitrary
commands. Pass it through `env` instead, where the script reads it as data.

## Telemetry

PowerShell honors `POWERSHELL_TELEMETRY_OPTOUT` to disable its usage telemetry.
Because a task definition cannot set container environment (the `exec` block is
`{ image, args }` only), opt out from inside your script when you want it —
`$env:POWERSHELL_TELEMETRY_OPTOUT = '1'` at the top has no effect on the already
started host, so set it for child `pwsh`/tooling you launch, or rely on the
Swale runtime which sets it in the execution environment.

## Inputs

| Input | Required | Default | Description |
|-------|----------|---------|-------------|
| `script` | yes | — | The PowerShell script to run. Parameterize by reading a variable the workflow sets under `env` (with `$env`), or by interpolating a trusted workflow expression. |

## Compute

**CPU.** No GPU is needed and scheduling it on a GPU compute type wastes money; GPU workloads belong in the `transformers` task (the GPU Python lane).

## Example

The task declares only `script`, so the example passes only `script` and the
script is self-contained — it writes to a relative `out/` directory under the
working directory rather than assuming any particular mount. The task starts in its own scratch directory (`$WORKFLOW_TASK_STORAGE`), which is writable and discarded when the task ends.

```yaml
name: PowerShell 7.6 example
compute_type: cpu-4
entry_point: main

blocks:
  main:
    tasks:
      report:
        name: Report
        uses: swaleio/powershell-7-6
        args:
          script: |
            $ErrorActionPreference = 'Stop'
            New-Item -ItemType Directory -Force -Path out | Out-Null
            $count = (Get-ChildItem -Recurse -File | Measure-Object).Count
            "file count: $count" | Set-Content out/report.txt
            Get-Content out/report.txt
```

## Emitting outputs

Append `key=value` lines to the file at `$env:WORKFLOW_TASK_OUTPUT` to publish
outputs for downstream tasks (declare them in a task that needs typed outputs;
this generic `powershell-7-6` task declares none).

---

For the workflow syntax these examples use, see the
[workflow definition reference](https://docs.swale.io/reference/workflow-definition-syntax)
in the [Swale documentation](https://docs.swale.io).

Licensed under the [MIT License](https://github.com/swaleio/task-definitions/blob/main/LICENSE).
