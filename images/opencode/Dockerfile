FROM node:24-trixie-slim@sha256:83079001d4ca6bf276035aa1c7b819b9542fc87a858a4fdc52ccc014bbf92143

# OpenCode's Linux x64 build, from the npm package that holds only that binary.
# OpenCode's main package pulls in every Linux build, four times the size, and
# keeps one of them.
# renovate: datasource=npm depName=@opencode/cli-linux-x64
ARG OPENCODE_VERSION=2.4.3

# git and ripgrep are what the assistant uses to read and search a repository.
# Nothing else is installed: building and testing the code is a later task's
# job, on that language's own image.
RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates git ripgrep \
 && rm -rf /var/lib/apt/lists/* \
 && npm install --global --no-update-notifier "@opencode/cli-linux-x64@${OPENCODE_VERSION}" \
 && npm cache clean --force \
 && ln -s /usr/local/lib/node_modules/@opencode/cli-linux-x64/bin/opencode /usr/local/bin/opencode \
 && userdel --remove node \
 && useradd --create-home --uid 1000 swale

# OpenCode's npm packages ship no license file, so the image carries its
# LICENSE, taken from its repository at the installed version. Its binary has
# Bun's runtime built in, so the image also carries Bun's LICENSE.md, taken from
# Bun's repository at the release the binary was built with, and it moves with
# that release.
COPY third-party-licenses/ /usr/share/licenses/

# The system configuration outranks every other: a task runs the version this
# image pins, so OpenCode never updates itself.
COPY opencode.json /etc/opencode/opencode.json

COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh

# The version of the tool this image is built around. Publishing tags the image
# with it, adding -r1, -r2, ... when that version is already published.
RUN HOME=/tmp opencode --version | grep -oE '[0-9]+(\.[0-9]+)+' | head -n 1 > /usr/share/swale-image-version
USER swale
WORKDIR /mnt/workspace
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]

# Per-image OCI metadata, and the single source of truth for it. The publish
# workflow reads the title and description out of this file and feeds them to
# docker/metadata-action, because a build --label always overrides a Dockerfile
# LABEL - without that the generated repository-wide description would win.
# The description also becomes the Docker Hub short description, which the
# registry does not read from labels at all.
LABEL org.opencontainers.image.title="OpenCode"
LABEL org.opencontainers.image.description="OpenCode, run unattended in Swale workflows. Backs the opencode task."
LABEL org.opencontainers.image.source="https://github.com/swaleio/task-definitions"
LABEL org.opencontainers.image.documentation="https://github.com/swaleio/task-definitions/blob/main/images/opencode/README.md"
LABEL org.opencontainers.image.licenses="MIT"
