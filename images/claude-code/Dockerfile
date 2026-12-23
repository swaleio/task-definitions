FROM node:24-trixie-slim@sha256:fc3d17e5f2086c620cceb5410af6a7b1e44e6e3079865fbd991101784c896fe6

# Claude Code from Anthropic's npm package, installed unmodified. Renovate moves
# it to the version Anthropic's `stable` channel names.
# renovate: datasource=npm depName=@anthropic-ai/claude-code
ARG CLAUDE_CODE_VERSION=2.1.352

# git and ripgrep are what the assistant uses to read and search a repository.
# Nothing else is installed: building and testing the code is a later task's
# job, on that language's own image. Claude Code is not open source, so its own
# license goes where the image's other license texts are.
RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates git ripgrep \
 && rm -rf /var/lib/apt/lists/* \
 && npm install --global --no-update-notifier "@anthropic-ai/claude-code@${CLAUDE_CODE_VERSION}" \
 && npm cache clean --force \
 && install -D -m 0644 /usr/local/lib/node_modules/@anthropic-ai/claude-code/LICENSE.md \
      /usr/share/licenses/claude-code/LICENSE.md \
 && userdel --remove node \
 && useradd --create-home --uid 1000 swale

# A task runs the version this image pins, so the assistant never updates
# itself. This one switch turns that off along with usage telemetry, error
# reports and the availability checks Claude Code otherwise makes to Anthropic,
# also when a gateway serves the model.
ENV CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1

COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh

# The version of the tool this image is built around. Publishing tags the image
# with it, adding -r1, -r2, ... when that version is already published.
RUN claude --version | cut -d' ' -f1 > /usr/share/swale-image-version
USER swale
WORKDIR /mnt/workspace
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]

# Per-image OCI metadata, and the single source of truth for it. The publish
# workflow reads the title and description out of this file and feeds them to
# docker/metadata-action, because a build --label always overrides a Dockerfile
# LABEL - without that the generated repository-wide description would win.
# The description also becomes the Docker Hub short description, which the
# registry does not read from labels at all.
LABEL org.opencontainers.image.title="Claude Code"
LABEL org.opencontainers.image.description="Anthropic's Claude Code, run unattended in Swale workflows."
LABEL org.opencontainers.image.source="https://github.com/swaleio/task-definitions"
LABEL org.opencontainers.image.documentation="https://github.com/swaleio/task-definitions/blob/main/images/claude-code/README.md"
LABEL org.opencontainers.image.licenses="LicenseRef-Claude-Code"
