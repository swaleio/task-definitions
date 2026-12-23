FROM debian:13-slim@sha256:faa19aad47c2bab02ff384beff2e98af8a452d6a089015a639b502e123d48979

# Debian's own ffmpeg build: signed packages, a full CPU codec set (libx264,
# libx265, libvpx, libaom, libopus, ...), and a version Debian keeps patched.
# Nothing is compiled here, so the image is the base plus what apt resolves.
RUN apt-get update \
 && apt-get install -y --no-install-recommends ffmpeg ca-certificates \
 && rm -rf /var/lib/apt/lists/* \
 && useradd --create-home --uid 1000 swale

# No ENTRYPOINT: the container's arguments are the full command line, with
# bash, ffmpeg and ffprobe on PATH.
# The version of the tool this image is built around. Publishing tags the image
# with it, adding -r1, -r2, ... when that version is already published.
RUN ffmpeg -version | head -n 1 | cut -d' ' -f3 | cut -d- -f1 > /usr/share/swale-image-version
USER swale
WORKDIR /mnt/workspace

# Per-image OCI metadata, and the single source of truth for it. The publish
# workflow reads the title and description out of this file and feeds them to
# docker/metadata-action, because a build --label always overrides a Dockerfile
# LABEL - without that the generated repository-wide description would win.
# The description also becomes the Docker Hub short description, which the
# registry does not read from labels at all.
LABEL org.opencontainers.image.title="FFmpeg"
LABEL org.opencontainers.image.description="FFmpeg and ffprobe for Swale workflows."
LABEL org.opencontainers.image.source="https://github.com/swaleio/task-definitions"
LABEL org.opencontainers.image.documentation="https://github.com/swaleio/task-definitions/blob/main/images/ffmpeg/README.md"
LABEL org.opencontainers.image.licenses="GPL-2.0-or-later"
