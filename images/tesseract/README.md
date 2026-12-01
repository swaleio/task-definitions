# tesseract

Swale-built image backing the `tesseract` task definition. It is Debian's own
build of [Tesseract](https://github.com/tesseract-ocr/tesseract), the
open-source OCR engine, with the trained data for every language and script
Debian packages, so a workflow can read scanned pages into text, searchable
PDF, hOCR, TSV, ALTO or PAGE.

- **Base:** `debian:13-slim`
- **Installed:** the `tesseract-ocr` and `tesseract-ocr-all` packages from
  Debian 13 (Tesseract 5.5, with 161 languages and scripts), signed and kept
  patched by Debian; nothing compiled here
- **User:** non-root `swale` (uid 1000)
- **`WORKDIR /mnt/workspace`**, **no `ENTRYPOINT`**

## Invocation

The image declares **no entrypoint**, so a task definition's `exec.args` are the
**full** command line: `["tesseract", "<image>", "<output base>", "-l",
"eng", "--psm", "3", "txt"]`. `tesseract --list-langs` lists the languages.

## Tags

Each tag is the version of Tesseract the image packages, such as `5.5.0`. A
rebuild that keeps that version, to pick up a fixed base image or wrapper,
adds `-r1`, `-r2`, and so on. A tag is never reused; `latest` follows the
newest publish.

## Building

From the repository root:

```sh
docker build -t swaleio/tesseract:dev images/tesseract
```

Merging a change under `images/tesseract` publishes the image under its next
tag; task definitions reference it by digest.

---

Built from [`images/tesseract`](https://github.com/swaleio/task-definitions/tree/main/images/tesseract) in the
[swaleio/task-definitions](https://github.com/swaleio/task-definitions) repository. For how a task definition
references an image, see the
[task definition reference](https://docs.swale.io/reference/task-definition-syntax)
in the [Swale documentation](https://docs.swale.io).

The Dockerfile is covered by the
[MIT License](https://github.com/swaleio/task-definitions/blob/main/LICENSE).
Tesseract and its language data are Apache-2.0-licensed.

This image also contains software from other projects, each under its own
license. The license texts its Debian packages ship, Tesseract's among them,
are inside the image, in `/usr/share/doc/<package>/copyright`. Source code for
its GPL and LGPL components:
`https://snapshot.debian.org/package/<source-package>/<version>/`.
We also provide that source code on request: see
[Third-party software](https://github.com/swaleio/task-definitions#third-party-software).
