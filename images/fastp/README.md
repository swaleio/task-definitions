# fastp

Swale-built image holding [fastp](https://github.com/OpenGene/fastp), which
trims adapters and low-quality bases from FASTQ reads, filters them, and writes
a JSON and an HTML quality report from before and after, in one pass.

- **Base:** `debian:13-slim`
- **Installed:** Bioconda's `fastp` package, with the libraries it needs from
  conda-forge, in `/opt/fastp`; nothing compiled here
- **User:** non-root `swale` (uid 1000)
- **No ENTRYPOINT:** the container's arguments are the full command line,
  with `bash` and `fastp` on `PATH` (`/opt/fastp/bin` comes first)
- **`WORKDIR /mnt/workspace`**

## Tags

Each tag is the version of fastp the image packages, such as `1.4.0`. A rebuild
that keeps that version, to pick up a fixed base image or library, adds `-r1`,
`-r2`, and so on. A tag is never reused; `latest` follows the newest publish.

## Building

From the repository root:

```sh
docker build -t swaleio/fastp:dev images/fastp
```

Merging a change under `images/fastp` publishes the image under its next tag;
task definitions reference it by digest.

---

Built from [`images/fastp`](https://github.com/swaleio/task-definitions/tree/main/images/fastp) in the
[swaleio/task-definitions](https://github.com/swaleio/task-definitions) repository. For how a task definition
references an image, see the
[task definition reference](https://docs.swale.io/reference/task-definition-syntax)
in the [Swale documentation](https://docs.swale.io).

The Dockerfile is covered by the
[MIT License](https://github.com/swaleio/task-definitions/blob/main/LICENSE).
fastp is MIT-licensed.

This image also contains software from other projects, each under its own
license. The license texts they ship are inside the image:
`/usr/share/licenses/<package>` for the conda packages, with the GCC runtime's
in `/opt/fastp/share/licenses`, and `/usr/share/doc/<package>/copyright` for
Debian's. `/opt/fastp/conda-meta` names every conda package with its version and
build. Source code for its GPL and LGPL components:

- Debian packages:
  `https://snapshot.debian.org/package/<source-package>/<version>/`
- Conda packages: the recipe each was built from names its source archive by
  URL and checksum. It is inside the package file, at `info/recipe`, whose URL
  `/opt/fastp/conda-meta/<package>.json` gives; the GCC runtime libraries are
  part of [GCC](https://gcc.gnu.org/).

We also provide that source code on request: see
[Third-party software](https://github.com/swaleio/task-definitions#third-party-software).
