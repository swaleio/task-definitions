FROM debian:13-slim@sha256:8aa5a7bf5a1955bddbe7d74fcdd0b91ab30e74362a8b73af672b0481b35b44a0

# Debian's own Tesseract build: signed packages and a version Debian keeps
# patched. tesseract-ocr-all brings the trained data for every language and
# script Debian packages, about 670 MB, so a task picks any of them with -l.
# Nothing is compiled here, so the image is the base plus what apt resolves.
RUN apt-get update \
 && apt-get install -y --no-install-recommends tesseract-ocr tesseract-ocr-all \
 && rm -rf /var/lib/apt/lists/* \
 && useradd --create-home --uid 1000 swale

# No ENTRYPOINT: a task definition's exec.args are the full command line
# (`tesseract <image> <output base> -l <languages> ...`).
# The version of the tool this image is built around. Publishing tags the image
# with it, adding -r1, -r2, ... when that version is already published.
RUN tesseract --version 2>&1 | sed -n 's/^tesseract \([0-9.]*\).*/\1/p' > /usr/share/swale-image-version \
 && test -s /usr/share/swale-image-version
USER swale
WORKDIR /mnt/workspace

# Per-image OCI metadata, and the single source of truth for it. The publish
# workflow reads the title and description out of this file and feeds them to
# docker/metadata-action, because a build --label always overrides a Dockerfile
# LABEL - without that the generated repository-wide description would win.
# The description also becomes the Docker Hub short description, which the
# registry does not read from labels at all.
LABEL org.opencontainers.image.title="Tesseract OCR"
LABEL org.opencontainers.image.description="Tesseract OCR with every language Debian packages, for Swale tasks. Backs the tesseract task."
LABEL org.opencontainers.image.source="https://github.com/swaleio/task-definitions"
LABEL org.opencontainers.image.documentation="https://github.com/swaleio/task-definitions/blob/main/images/tesseract/README.md"
LABEL org.opencontainers.image.licenses="Apache-2.0"
