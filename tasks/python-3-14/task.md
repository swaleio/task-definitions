---
name: Python 3.14
description: Runs an arbitrary Python 3.14 script. The escape hatch for anything without a dedicated task.
category: languages
inputs:
  script:
    description: The Python program to run. Parameterize it by reading a variable the workflow sets under env (with os.environ), or by interpolating a trusted workflow expression into the program text.
    required: true
exec:
  # docker.io/library/python:3.14.11-trixie
  image: docker.io/library/python@sha256:1a2244eb9c1f40330594e20bc12c862ec8c3aba4ad6f8d027305f24e5330f561
  args:
    - bash
    - -lc
    - 'cd "$WORKFLOW_TASK_STORAGE" && printf %s "$INPUT_SCRIPT" > /tmp/run.py && exec python /tmp/run.py'
---

# Python 3.14

Writes your `script` to `/tmp/run.py` and runs it with `python` (CPU-only
Python 3.14), so tracebacks, multi-line programs, and standard-library imports
all behave exactly as they do in a normal interpreter.

It runs on the official Python image, whose own packages are read-only. A
script that needs a package the image lacks installs it with `pip` into a
writable directory and puts that directory on `sys.path` before importing it:

```python
import subprocess, sys

subprocess.run([sys.executable, "-m", "pip", "install", "--quiet", "--target", "/tmp/deps", "httpx"], check=True)
sys.path.insert(0, "/tmp/deps")
import httpx
```

The image is the full one, not slim, so it has the system libraries most
wheels load and a C compiler for packages that build from source.

`pip install --user` does not work inside one script: Python adds the user
package directory to `sys.path` only if it exists when the interpreter starts.
This is a **CPU** task: there is no CUDA/GPU stack and no `torch` — use a
GPU-typed task for accelerated workloads.

## Parameterizing

This task declares only `script`, so there are no extra args to pass — the
example below passes `script` and nothing else. To feed a value into the
program, either:

- declare it under the task's `env` in the workflow (for example
  `RESULT: ${{ tasks.x.outputs.y }}`) and read it inside the program as a
  variable (`os.environ["RESULT"]`), or
- interpolate a **trusted** workflow expression — `${{ inputs.x }}` or
  `${{ tasks.x.outputs.y }}` — into the program text before it runs.

Never interpolate an **untrusted** value into the program text: it is executed
as Python, so an attacker-controlled expression could inject arbitrary code.
Pass it through `env` instead, where the program reads it as data.

## Inputs

| Input | Required | Default | Description |
|-------|----------|---------|-------------|
| `script` | yes | — | The Python program to run. Parameterize by reading a variable the workflow sets under `env` (with `os.environ`), or by interpolating a trusted workflow expression. |

## Emitting outputs

Append `key=value` lines to the file at `$WORKFLOW_TASK_OUTPUT` to publish
outputs for downstream tasks (declare them in a task that needs typed outputs;
this generic `python-3-14` task declares none, so emitting a key here would fail the
task — exchange results through files instead: write to the working directory,
or to the shared workspace (`$WORKFLOW_STORAGE` in the container) when a later task must read them).

## Compute

**CPU.** No GPU is needed and scheduling it on a GPU compute type wastes money; GPU workloads belong in the `transformers` task (the GPU Python lane).

## Example

The task declares only `script`, so the example passes only `script` and the
program is self-contained — it writes to a relative `out/` directory under the
working directory rather than assuming any particular mount. The task starts in its own scratch directory (`$WORKFLOW_TASK_STORAGE`), which is writable and discarded when the task ends.

```yaml
name: Python 3.14 example
compute_type: cpu-4
entry_point: main

blocks:
  main:
    tasks:
      summarize:
        name: Summarize
        uses: swaleio/python-3-14
        args:
          script: |
            from pathlib import Path

            out = Path("out")
            out.mkdir(exist_ok=True)
            rows = [f"row {i}" for i in range(100)]
            (out / "data.txt").write_text("\n".join(rows))

            print(f"wrote {len(rows)} rows")
```

---

For the workflow syntax these examples use, see the
[workflow definition reference](https://docs.swale.io/reference/workflow-definition-syntax)
in the [Swale documentation](https://docs.swale.io).

Licensed under the [MIT License](https://github.com/swaleio/task-definitions/blob/main/LICENSE).
