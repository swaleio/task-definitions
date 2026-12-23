# codex

Swale-built image that runs
[Codex CLI](https://github.com/openai/codex), OpenAI's coding agent, once and
unattended in a directory the caller names, and emits the agent's final answer
as a task output.

- **Base:** `node:24-trixie-slim`
- **Installed:** Codex CLI from OpenAI's npm package `@openai/codex`, at the
  version pinned in the
  [`Dockerfile`](https://github.com/swaleio/task-definitions/blob/main/images/codex/Dockerfile),
  plus `git` and `ripgrep`
- **User:** non-root `swale` (uid 1000)
- **Telemetry:** off (`analytics.enabled=false`, `feedback.enabled=false`).
  Codex checks for updates only in its interactive mode.
- **Feature flag lookups and plugins:** off (`--disable statsig_gates`,
  `--disable plugins`), so with `INPUT_BASE_URL` Codex itself contacts only that
  server
- **`WORKDIR /mnt/workspace`**, **`ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]`**

## Invocation

The entrypoint takes no arguments. It reads the task's inputs from the platform's
`INPUT_*` environment variables, changes into `INPUT_DIRECTORY` and runs
`codex exec --ephemeral --skip-git-repo-check` with the prompt as one argument
and stdin closed:

| Input env | Effect |
|-----------|--------|
| `INPUT_PROMPT` | The instructions, passed as a single argument. Required. |
| `INPUT_DIRECTORY` | The full path the agent works in. Required. |
| `INPUT_MODEL` | The model, passed as `--model`. Required. |
| `INPUT_API_KEY` | Exported as `CODEX_API_KEY` when set. Pass a secret. |
| `INPUT_BASE_URL` | When set, a provider for a server that speaks OpenAI's Responses API, whose key is `INPUT_API_KEY`. |
| `INPUT_PERMISSION` | `read`: no edits, and commands only inside Codex's own sandbox, which blocks file changes and the network (`--sandbox read-only`). `edit` (default): file edits, and commands inside Codex's own sandbox, which keeps them to the directory and offline (`--sandbox workspace-write`). `full`: everything, with no sandbox (`--dangerously-bypass-approvals-and-sandbox`). |
| `INPUT_RESULT_PATH` | When set, the final answer is also written to this file. |
| `INPUT_MAX_MINUTES` | The run stops after this many minutes (default 60) and the task fails. |

## Output

After a successful run, the entrypoint appends

```
result=<the final answer as a JSON string>
```

to `$WORKFLOW_TASK_OUTPUT`. The consuming task must declare a `result` output.

## Tags

Each tag is the version of Codex CLI the image packages, such as `0.173.0`. A
rebuild that keeps that version, to pick up a fixed base image or wrapper,
adds `-r1`, `-r2`, and so on. A tag is never reused; `latest` follows the
newest publish.

## Building

From the repository root:

```sh
docker build -t swaleio/codex:dev images/codex
```

Merging a change under `images/codex` publishes the image under its next tag;
task definitions reference it by digest.

---

Built from [`images/codex`](https://github.com/swaleio/task-definitions/tree/main/images/codex) in the
[swaleio/task-definitions](https://github.com/swaleio/task-definitions) repository. For how a task definition
references an image, see the
[task definition reference](https://docs.swale.io/reference/task-definition-syntax)
in the [Swale documentation](https://docs.swale.io).

Codex CLI is a product of OpenAI. This image is built by Swale; OpenAI does not
build, endorse or support it.

The Dockerfile and entrypoint are covered by the
[MIT License](https://github.com/swaleio/task-definitions/blob/main/LICENSE).
Codex CLI is Apache-2.0-licensed; its license and notice are inside the image
in `/usr/share/licenses/codex`.

This image also contains software from other projects, each under its own
license. The license texts those projects ship are inside the image:
`/usr/share/doc/<package>/copyright` for Debian packages,
`/usr/local/LICENSE` for Node.js, and `codex-resources/voice/licenses` in the
Codex package for the libraries it bundles. Source code for its GPL and LGPL
components:

- Debian packages:
  `https://snapshot.debian.org/package/<source-package>/<version>/`
- GStreamer, GLib and libintl, which the Codex package bundles: the source
  archives that `codex-resources/voice/sources.json` in the package lists
- bubblewrap, which the Codex package bundles as its sandbox: vendored in
  `https://github.com/openai/codex/tree/rust-v<version>/codex-rs/vendor/bubblewrap`

We also provide that source code on request: see
[Third-party software](https://github.com/swaleio/task-definitions#third-party-software).
