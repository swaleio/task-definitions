FROM debian:13-slim@sha256:faa19aad47c2bab02ff384beff2e98af8a452d6a089015a639b502e123d48979

# Debian 13 slim as it is, plus the non-root `swale` user the container runs as.
# Its tag names the Bash it holds: the Debian tag names the distribution
# instead.
RUN useradd --create-home --uid 1000 swale

# No ENTRYPOINT: the container's arguments are the full command line.

# The version of the tool this image is built around. Publishing tags the image
# with it, adding -r1, -r2, ... when that version is already published.
RUN bash -c 'echo "${BASH_VERSINFO[0]}.${BASH_VERSINFO[1]}.${BASH_VERSINFO[2]}"' > /usr/share/swale-image-version
USER swale
WORKDIR /mnt/workspace

# Per-image OCI metadata, and the single source of truth for it. The publish
# workflow reads the title and description out of this file and feeds them to
# docker/metadata-action, because a build --label always overrides a Dockerfile
# LABEL - without that the generated repository-wide description would win.
# The description also becomes the Docker Hub short description, which the
# registry does not read from labels at all.
LABEL org.opencontainers.image.title="Bash"
LABEL org.opencontainers.image.description="Bash on Debian 13 slim for Swale workflows."
LABEL org.opencontainers.image.source="https://github.com/swaleio/task-definitions"
LABEL org.opencontainers.image.documentation="https://github.com/swaleio/task-definitions/blob/main/images/bash/README.md"
LABEL org.opencontainers.image.licenses="GPL-3.0-or-later"
