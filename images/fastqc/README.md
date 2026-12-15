# FastQC

Swale-built image holding
[FastQC](https://www.bioinformatics.babraham.ac.uk/projects/fastqc/), which
reads FASTQ, SAM or BAM files and writes an HTML report and a zip of data
tables on their quality: per-base quality, GC content, duplication,
overrepresented sequences and adapter content.

- **Base:** `debian:13-slim`
- **Installed:** Bioconda's `fastqc` package, with the Java runtime (OpenJDK),
  Python, fonts and libraries it needs from conda-forge, in `/opt/fastqc`;
  nothing compiled here
- **User:** non-root `swale` (uid 1000)
- **No ENTRYPOINT:** the container's arguments are the full command line,
  with `bash`, `fastqc` and `java` on `PATH` (`/opt/fastqc/bin` comes first)
- **`WORKDIR /mnt/workspace`**

## Tags

Each tag is the version of FastQC the image packages, such as `0.13.0`. A
rebuild that keeps that version, to pick up a fixed base image or library, adds
`-r1`, `-r2`, and so on. A tag is never reused; `latest` follows the newest
publish.

## Building

From the repository root:

```sh
docker build -t swaleio/fastqc:dev images/fastqc
```

Merging a change under `images/fastqc` publishes the image under its next tag;
task definitions reference it by digest.

---

Built from [`images/fastqc`](https://github.com/swaleio/task-definitions/tree/main/images/fastqc) in the
[swaleio/task-definitions](https://github.com/swaleio/task-definitions) repository. For how a task definition
references an image, see the
[task definition reference](https://docs.swale.io/reference/task-definition-syntax)
in the [Swale documentation](https://docs.swale.io).

The Dockerfile is covered by the
[MIT License](https://github.com/swaleio/task-definitions/blob/main/LICENSE).
FastQC is GPL-3.0-or-later.

This image also contains software from other projects, each under its own
license, OpenJDK's GPL version 2 with the Classpath exception among them.
The license texts they ship are inside the image:
`/usr/share/licenses/<package>` for the conda packages, FastQC's and OpenJDK's
among them, with the GCC runtime's in `/opt/fastqc/share/licenses`, and
`/usr/share/doc/<package>/copyright` for Debian's. `/opt/fastqc/conda-meta`
names every conda package with its version and build. Source code for its GPL
and LGPL components, FastQC and OpenJDK among them:

- FastQC: `https://github.com/s-andrews/FastQC/tree/v<version>`, at the
  version the image's tag names
- Debian packages:
  `https://snapshot.debian.org/package/<source-package>/<version>/`
- Conda packages, OpenJDK among them: the recipe each was built from names its
  source archive by URL and checksum. It is inside the package file, at
  `info/recipe`, whose URL `/opt/fastqc/conda-meta/<package>.json` gives; the
  GCC runtime libraries are part of [GCC](https://gcc.gnu.org/).

We also provide that source code on request: see
[Third-party software](https://github.com/swaleio/task-definitions#third-party-software).
