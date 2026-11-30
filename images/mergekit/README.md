# mergekit

Swale-built image backing the `mergekit` task definition. It installs
[mergekit](https://github.com/arcee-ai/mergekit), the model-merging toolkit, and
the Hugging Face stack it loads models with, on top of the official PyTorch CUDA
runtime, so a workflow can merge models from a YAML config without a build
step.

- **Base:** the official PyTorch CUDA runtime image (`pytorch/pytorch`, CUDA
  13.0, cuDNN 9)
- **Installed:** mergekit, Transformers, Accelerate, PEFT and the Hugging Face
  Hub client, at the versions pinned in
  [`requirements.txt`](https://github.com/swaleio/task-definitions/blob/main/images/mergekit/requirements.txt)
- **User:** non-root `swale` (uid 1000)
- **`WORKDIR /mnt/workspace`**, **no `ENTRYPOINT`**

## Invocation

The image declares **no entrypoint**, so a task definition's `exec.args` are the
**full** command line: `["mergekit-yaml", "<config>", "<output_dir>",
"--device", "cpu"]`. The image also has mergekit's other commands on `PATH`,
such as `mergekit-moe` and `mergekit-extract-lora`.

## Compute

Merging runs on the CPU by default. On a GPU compute type, `--device cuda` runs
the merge arithmetic on the GPU.

## License

mergekit is licensed under the GNU Lesser General Public License 3.0, which adds
permissions to the GNU General Public License 3.0. The image carries both texts
in `/usr/share/licenses/mergekit/`, and mergekit's unmodified Python source is
installed in it, under `/usr/local/lib/python3.12/dist-packages/mergekit`.

## Tags

Each tag is the version of mergekit the image packages, such as `0.1.5`. A
rebuild that keeps that version, to pick up a fixed base image or wrapper,
adds `-r1`, `-r2`, and so on. A tag is never reused; `latest` follows the
newest publish.

## Building

From the repository root:

```sh
docker build -t swaleio/mergekit:dev images/mergekit
```

Merging a change under `images/mergekit` publishes the image under its next tag;
task definitions reference it by digest.

---

Built from [`images/mergekit`](https://github.com/swaleio/task-definitions/tree/main/images/mergekit) in the
[swaleio/task-definitions](https://github.com/swaleio/task-definitions) repository. For how a task definition
references an image, see the
[task definition reference](https://docs.swale.io/reference/task-definition-syntax)
in the [Swale documentation](https://docs.swale.io).

The Dockerfile is covered by the
[MIT License](https://github.com/swaleio/task-definitions/blob/main/LICENSE). The software this image packages keeps
its own licenses, which ship inside the image.
