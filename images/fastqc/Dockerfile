# FastQC's own build is Bioconda's, which brings the Java runtime and Perl it
# runs on from conda-forge, so this image installs that package rather than
# assembling them. micromamba installs one pinned version into /opt/fastqc, at
# the path the final stage runs it from, because conda writes its prefix into
# the files it installs. It reads only conda-forge and Bioconda, in that order
# of priority, as Bioconda asks.
FROM mambaorg/micromamba:2.10.0-debian13-slim@sha256:e1476182cd40eb1f7c0cfae4adec9bfd78f3d7f05c61368306abfdc8939c1198 AS build

USER root
RUN apt-get update \
 && apt-get install -y --no-install-recommends jq \
 && rm -rf /var/lib/apt/lists/*

# renovate: datasource=conda depName=bioconda/fastqc
ARG FASTQC_VERSION=0.13.0

RUN micromamba create --yes --prefix /opt/fastqc \
      --override-channels --channel conda-forge --channel bioconda --channel-priority strict \
      "fastqc=${FASTQC_VERSION}"

# A conda package keeps its license texts in the package cache, not in the
# environment, so copy each one's to /licenses/<package> for the final stage.
RUN for record in /opt/fastqc/conda-meta/*.json; do \
      name=$(jq -r .name "$record"); \
      dir=$(jq -r .extracted_package_dir "$record"); \
      if [ -d "$dir/info/licenses" ]; then \
        mkdir -p "/licenses/$name" && cp -R "$dir/info/licenses/." "/licenses/$name/"; \
      fi; \
    done \
 && test -n "$(ls -A /licenses/fastqc)"

FROM debian:13-slim@sha256:8aa5a7bf5a1955bddbe7d74fcdd0b91ab30e74362a8b73af672b0481b35b44a0

COPY --from=build /opt/fastqc /opt/fastqc
COPY --from=build /licenses /usr/share/licenses
ENV PATH=/opt/fastqc/bin:$PATH
RUN useradd --create-home --uid 1000 swale

# No ENTRYPOINT: the container's arguments are the full command line, with
# bash, fastqc and java on PATH.
# The version of the tool this image is built around. Publishing tags the image
# with it, adding -r1, -r2, ... when that version is already published.
RUN fastqc --version | sed -n 's/^FastQC v\([0-9.]*\).*/\1/p' > /usr/share/swale-image-version \
 && test -s /usr/share/swale-image-version
USER swale
WORKDIR /mnt/workspace

# Per-image OCI metadata, and the single source of truth for it. The publish
# workflow reads the title and description out of this file and feeds them to
# docker/metadata-action, because a build --label always overrides a Dockerfile
# LABEL - without that the generated repository-wide description would win.
# The description also becomes the Docker Hub short description, which the
# registry does not read from labels at all.
LABEL org.opencontainers.image.title="FastQC"
LABEL org.opencontainers.image.description="FastQC quality reports for sequencing reads in Swale workflows."
LABEL org.opencontainers.image.source="https://github.com/swaleio/task-definitions"
LABEL org.opencontainers.image.documentation="https://github.com/swaleio/task-definitions/blob/main/images/fastqc/README.md"
LABEL org.opencontainers.image.licenses="GPL-3.0-or-later"
