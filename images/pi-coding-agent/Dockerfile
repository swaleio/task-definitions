FROM node:24-trixie-slim@sha256:dba4ec110a0d6a2f5c030319586a231e634325e344b80577e25f9cbf303aa6f7

# Pi from Earendil's npm package.
# renovate: datasource=npm depName=@earendil-works/pi-coding-agent
ARG PI_VERSION=1.10.0

# git and ripgrep are what the assistant uses to read and search a repository.
# Nothing else is installed: building and testing the code is a later task's
# job, on that language's own image.
RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates git ripgrep \
 && rm -rf /var/lib/apt/lists/* \
 && npm install --global --no-update-notifier "@earendil-works/pi-coding-agent@${PI_VERSION}" \
 && npm cache clean --force \
 && userdel --remove node \
 && useradd --create-home --uid 1000 swale

# Pi's npm packages ship no license file, nor do a few of their dependencies,
# so the image carries each project's license, taken from its repository: the
# AWS SDK for JavaScript, data-uri-to-buffer (whose license is in its README)
# and standard-webhooks.
COPY third-party-licenses/ /usr/share/licenses/

# A task runs the version this image pins, so Pi makes no network calls of its
# own at startup, the update check among them.
ENV PI_OFFLINE=1

COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh

# The version of the tool this image is built around. Publishing tags the image
# with it, adding -r1, -r2, ... when that version is already published.
RUN HOME=/tmp pi --version > /usr/share/swale-image-version
USER swale
WORKDIR /mnt/workspace
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]

# Per-image OCI metadata, and the single source of truth for it. The publish
# workflow reads the title and description out of this file and feeds them to
# docker/metadata-action, because a build --label always overrides a Dockerfile
# LABEL - without that the generated repository-wide description would win.
# The description also becomes the Docker Hub short description, which the
# registry does not read from labels at all.
LABEL org.opencontainers.image.title="Pi"
LABEL org.opencontainers.image.description="Pi, the coding agent, run unattended in Swale workflows. Backs the pi-coding-agent task."
LABEL org.opencontainers.image.source="https://github.com/swaleio/task-definitions"
LABEL org.opencontainers.image.documentation="https://github.com/swaleio/task-definitions/blob/main/images/pi-coding-agent/README.md"
LABEL org.opencontainers.image.licenses="MIT"
