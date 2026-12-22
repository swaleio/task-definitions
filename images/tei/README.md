# tei

Swale-built image that runs Hugging
Face's [Text Embeddings Inference](https://github.com/huggingface/text-embeddings-inference)
(TEI) server, which serves embedding, reranker and sequence-classification
models over HTTP, on top of TEI's own CUDA image, adjusted for how Swale runs a
task.

- **Base:** TEI's `cuda-<version>` image, which holds a build of the server for
  each GPU generation TEI supports and an entrypoint that picks the one for the
  GPU it finds
- **Changes:** the Hub model cache moves from `/data`, which a task cannot
  write, to the task's home directory, unless `HUGGINGFACE_HUB_CACHE` names
  another; the default port is 8080 rather than 80; the image records TEI's
  version
- **User:** non-root `swale` (uid 1000)
- **`WORKDIR /mnt/workspace`**, **`ENTRYPOINT`** a wrapper that starts TEI's
  own entrypoint

## Invocation

The container's arguments are the server's options, such as
`--model-id <repo id or directory> --hostname 0.0.0.0 --port 8080`. TEI reads
its listen address from `HOSTNAME` when `--hostname` is
not given, which in a container holds the container's host name, so pass it.

## GPU

The image starts only where `nvidia-smi` finds a GPU that TEI has a build for;
on a CPU compute type, or on a GPU of another generation, it exits at once.
[TEI's entrypoint](https://github.com/huggingface/text-embeddings-inference/blob/main/cuda-all-entrypoint.sh)
lists its builds by CUDA compute capability.

## Tags

Each tag is the TEI version the image packages, such as `1.10.0`. A rebuild
that keeps that version, to pick up a fixed base image or wrapper, adds `-r1`,
`-r2`, and so on. A tag is never reused; `latest` follows the newest publish.

## Building

From the repository root:

```sh
docker build -t swaleio/tei:dev images/tei
```

Merging a change under `images/tei` publishes the image under its next tag;
task definitions reference it by digest.

---

Built from [`images/tei`](https://github.com/swaleio/task-definitions/tree/main/images/tei) in the
[swaleio/task-definitions](https://github.com/swaleio/task-definitions) repository. For how a task definition
references an image, see the
[task definition reference](https://docs.swale.io/reference/task-definition-syntax)
in the [Swale documentation](https://docs.swale.io).

The Dockerfile and entrypoint are covered by the
[MIT License](https://github.com/swaleio/task-definitions/blob/main/LICENSE).
Text Embeddings Inference is Apache-2.0-licensed; its license text ships inside
the image in `/usr/share/licenses/text-embeddings-inference`.

This image also contains software from other projects, each under its own
license. The license texts its Ubuntu packages ship are inside the image, in
`/usr/share/doc/<package>/copyright`. Source code for its GPL and LGPL
components: `https://launchpad.net/ubuntu/+source/<source-package>/<version>`.
We also provide that source code on request: see
[Third-party software](https://github.com/swaleio/task-definitions#third-party-software).

It also contains NVIDIA software, which is not open source. NVIDIA licenses it
under the
[NVIDIA Deep Learning Container License](https://developer.nvidia.com/ngc/nvidia-deep-learning-container-license),
which you accept by pulling or using this image; a copy is at
`/NGC-DL-CONTAINER-LICENSE`.
