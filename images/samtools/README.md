# samtools

Swale-built image holding [SAMtools](https://www.htslib.org/), the suite of
commands that sort, index, filter, convert and summarize alignments in SAM,
BAM and CRAM files, with HTSlib's `bgzip` and `tabix`.

- **Base:** `debian:13-slim`
- **Installed:** Bioconda's `samtools` package, with HTSlib and the libraries
  they need from conda-forge, in `/opt/samtools`; nothing compiled here
- **User:** non-root `swale` (uid 1000)
- **No ENTRYPOINT:** the container's arguments are the full command line,
  with `bash`, `samtools`, `bgzip` and `tabix` on `PATH` (`/opt/samtools/bin`
  comes first)
- **`WORKDIR /mnt/workspace`**

## Tags

Each tag is the version of SAMtools the image packages, such as `1.25`. A
rebuild that keeps that version, to pick up a fixed base image or library, adds
`-r1`, `-r2`, and so on. A tag is never reused; `latest` follows the newest
publish.

## Building

From the repository root:

```sh
docker build -t swaleio/samtools:dev images/samtools
```

Merging a change under `images/samtools` publishes the image under its next tag;
task definitions reference it by digest.

---

Built from [`images/samtools`](https://github.com/swaleio/task-definitions/tree/main/images/samtools) in the
[swaleio/task-definitions](https://github.com/swaleio/task-definitions) repository. For how a task definition
references an image, see the
[task definition reference](https://docs.swale.io/reference/task-definition-syntax)
in the [Swale documentation](https://docs.swale.io).

The Dockerfile is covered by the
[MIT License](https://github.com/swaleio/task-definitions/blob/main/LICENSE).
SAMtools and HTSlib are MIT-licensed.

This image also contains software from other projects, each under its own
license. The license texts they ship are inside the image:
`/usr/share/licenses/<package>` for the conda packages, with the GCC runtime's
in `/opt/samtools/share/licenses`, and `/usr/share/doc/<package>/copyright` for
Debian's. `/opt/samtools/conda-meta` names every conda package with its version
and build. Source code for its GPL and LGPL components:

- Debian packages:
  `https://snapshot.debian.org/package/<source-package>/<version>/`
- Conda packages: the recipe each was built from names its source archive by
  URL and checksum. It is inside the package file, at `info/recipe`, whose URL
  `/opt/samtools/conda-meta/<package>.json` gives; the GCC runtime libraries are
  part of [GCC](https://gcc.gnu.org/).

We also provide that source code on request: see
[Third-party software](https://github.com/swaleio/task-definitions#third-party-software).
