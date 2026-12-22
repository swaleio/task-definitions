FROM alpine/git:2.56.1@sha256:9715cfe170c5ace9f686bf65e325bca30296b8ad7ba20a910e4db2df17a224d5

RUN apk add --no-cache git-lfs openssh-client ca-certificates \
 && git lfs install --system \
 && adduser -D -u 1000 swale

COPY entrypoint.sh /opt/git/entrypoint.sh
RUN chmod +x /opt/git/entrypoint.sh

# The version of the tool this image is built around. Publishing tags the image
# with it, adding -r1, -r2, ... when that version is already published.
RUN git --version | cut -d' ' -f3 > /usr/share/swale-image-version
USER swale
WORKDIR /mnt/workspace
ENTRYPOINT ["/opt/git/entrypoint.sh"]

# Per-image OCI metadata, and the single source of truth for it. The publish
# workflow reads the title and description out of this file and feeds them to
# docker/metadata-action, because a build --label always overrides a Dockerfile
# LABEL - without that the generated repository-wide description would win.
# The description also becomes the Docker Hub short description, which the
# registry does not read from labels at all.
LABEL org.opencontainers.image.title="Git"
LABEL org.opencontainers.image.description="Git with LFS and non-interactive token auth for Swale workflows."
LABEL org.opencontainers.image.source="https://github.com/swaleio/task-definitions"
LABEL org.opencontainers.image.documentation="https://github.com/swaleio/task-definitions/blob/main/images/git/README.md"
LABEL org.opencontainers.image.licenses="GPL-2.0-only"
