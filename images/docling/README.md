# docling

Swale-built image backing the `docling` task definition. It installs
[Docling](https://github.com/docling-project/docling), which converts PDF,
Word, PowerPoint, Excel, HTML and image files into Markdown, JSON, HTML or
plain text, reading page layout, tables and reading order with its own models
and recognizing scanned text with OCR. The models are in the image, so a task
converts without downloading anything.

- **Base:** the official PyTorch CUDA runtime image (`pytorch/pytorch`, CUDA
  13.0, cuDNN 9); its CUDA build of PyTorch also runs on a CPU
- **Installed:** Docling at the version pinned in
  [`requirements.txt`](https://github.com/swaleio/task-definitions/blob/main/images/docling/requirements.txt),
  and the models it downloads by default in `/opt/docling/models`, which
  `DOCLING_ARTIFACTS_PATH` names
- **User:** non-root `swale` (uid 1000)
- **`WORKDIR /mnt/workspace`**, **no `ENTRYPOINT`**

## Invocation

The image declares **no entrypoint**, so a task definition's `exec.args` are the
**full** command line: `["docling", "convert", "<source>", "--output",
"<dir>", "--to", "md"]`.

## Compute

Docling runs on the GPU when the compute type has one and on the CPU otherwise.

## Models and licenses

[`NOTICE.md`](https://github.com/swaleio/task-definitions/blob/main/images/docling/NOTICE.md)
lists the models in the image, where each comes from and its license:
Apache-2.0, CDLA-Permissive-2.0 or MIT. The notice and the license texts ship
inside the image in `/usr/share/licenses/docling-models`.

## Tags

Each tag is the version of Docling the image packages, such as `2.155.0`. A
rebuild that keeps that version, to pick up a fixed base image or wrapper,
adds `-r1`, `-r2`, and so on. A tag is never reused; `latest` follows the
newest publish.

## Building

From the repository root:

```sh
docker build -t swaleio/docling:dev images/docling
```

Merging a change under `images/docling` publishes the image under its next tag;
task definitions reference it by digest.

---

Built from [`images/docling`](https://github.com/swaleio/task-definitions/tree/main/images/docling) in the
[swaleio/task-definitions](https://github.com/swaleio/task-definitions) repository. For how a task definition
references an image, see the
[task definition reference](https://docs.swale.io/reference/task-definition-syntax)
in the [Swale documentation](https://docs.swale.io).

The Dockerfile is covered by the
[MIT License](https://github.com/swaleio/task-definitions/blob/main/LICENSE). Docling is MIT-licensed; it and the
models keep their own licenses, which ship inside the image.
