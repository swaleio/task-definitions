# Bowtie 2

Swale-built image holding [Bowtie 2](https://github.com/BenLangmead/bowtie2),
which aligns sequencing reads to a reference genome, with
[samtools](https://www.htslib.org/) beside it, so the aligner's output can be
sorted, filtered or converted to BAM in the same command.

- **Base:** `debian:13-slim`
- **Installed:** Bioconda's `bowtie2` and `samtools` packages, with the Perl,
  Python and libraries they need from conda-forge, in `/opt/bowtie2`; nothing
  compiled here
- **User:** non-root `swale` (uid 1000)
- **No ENTRYPOINT:** the container's arguments are the full command line,
  with `bash`, `bowtie2`, `bowtie2-build`, `bowtie2-inspect`, `samtools`,
  `bgzip` and `tabix` on `PATH` (`/opt/bowtie2/bin` comes first)
- **`WORKDIR /mnt/workspace`**

## Tags

Each tag is the version of Bowtie 2 the image packages, such as `2.5.5`. A
rebuild that keeps that version, to pick up a fixed base image, a new samtools
or a library, adds `-r1`, `-r2`, and so on. A tag is never reused; `latest`
follows the newest publish.

## Building

From the repository root:

```sh
docker build -t swaleio/bowtie2:dev images/bowtie2
```

Merging a change under `images/bowtie2` publishes the image under its next tag;
task definitions reference it by digest.

---

Built from [`images/bowtie2`](https://github.com/swaleio/task-definitions/tree/main/images/bowtie2) in the
[swaleio/task-definitions](https://github.com/swaleio/task-definitions) repository. For how a task definition
references an image, see the
[task definition reference](https://docs.swale.io/reference/task-definition-syntax)
in the [Swale documentation](https://docs.swale.io).

The Dockerfile is covered by the
[MIT License](https://github.com/swaleio/task-definitions/blob/main/LICENSE).
Bowtie 2 is GPL-3.0-or-later, and samtools and htslib are MIT-licensed.

This image also contains software from other projects, each under its own
license. The license texts they ship are inside the image:
`/usr/share/licenses/<package>` for the conda packages, Bowtie 2's among them,
with the GCC runtime's in `/opt/bowtie2/share/licenses`, and
`/usr/share/doc/<package>/copyright` for Debian's. `/opt/bowtie2/conda-meta`
names every conda package with its version and build. Source code for its GPL
and LGPL components, Bowtie 2 among them:

- Bowtie 2: `https://github.com/BenLangmead/bowtie2/tree/v<version>`, at the
  version the image's tag names
- Debian packages:
  `https://snapshot.debian.org/package/<source-package>/<version>/`
- Conda packages: the recipe each was built from names its source archive by
  URL and checksum. It is inside the package file, at `info/recipe`, whose URL
  `/opt/bowtie2/conda-meta/<package>.json` gives; the GCC runtime libraries are
  part of [GCC](https://gcc.gnu.org/).

We also provide that source code on request: see
[Third-party software](https://github.com/swaleio/task-definitions#third-party-software).
