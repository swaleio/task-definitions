FROM node:24-trixie-slim@sha256:83079001d4ca6bf276035aa1c7b819b9542fc87a858a4fdc52ccc014bbf92143

# Gemini CLI from Google's npm package.
# renovate: datasource=npm depName=@google/gemini-cli
ARG GEMINI_CLI_VERSION=0.72.0

# git and ripgrep are what the assistant uses to read and search a repository.
# Nothing else is installed: building and testing the code is a later task's
# job, on that language's own image.
RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates git ripgrep \
 && rm -rf /var/lib/apt/lists/* \
 && npm install --global --no-update-notifier "@google/gemini-cli@${GEMINI_CLI_VERSION}" \
 && npm cache clean --force \
 && userdel --remove node \
 && useradd --create-home --uid 1000 swale

# One of Gemini CLI's npm dependencies, node-pty's Linux build, ships no license
# file, so the image carries the project's license, taken from its repository
# at the installed version.
COPY third-party-licenses/ /usr/share/licenses/

# System settings outrank every other settings file: a task runs the version
# this image pins, so the CLI never updates itself, and it sends Google no
# usage statistics.
COPY settings.json /etc/gemini-cli/settings.json

COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh

# The version of the tool this image is built around. Publishing tags the image
# with it, adding -r1, -r2, ... when that version is already published.
RUN gemini --version > /usr/share/swale-image-version
USER swale
WORKDIR /mnt/workspace
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]

# Per-image OCI metadata, and the single source of truth for it. The publish
# workflow reads the title and description out of this file and feeds them to
# docker/metadata-action, because a build --label always overrides a Dockerfile
# LABEL - without that the generated repository-wide description would win.
# The description also becomes the Docker Hub short description, which the
# registry does not read from labels at all.
LABEL org.opencontainers.image.title="Gemini CLI"
LABEL org.opencontainers.image.description="Google's Gemini CLI, run unattended in Swale workflows. Backs the gemini-cli task."
LABEL org.opencontainers.image.source="https://github.com/swaleio/task-definitions"
LABEL org.opencontainers.image.documentation="https://github.com/swaleio/task-definitions/blob/main/images/gemini-cli/README.md"
LABEL org.opencontainers.image.licenses="Apache-2.0"
