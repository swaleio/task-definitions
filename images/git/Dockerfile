FROM ubuntu:26.04@sha256:d66b366dac61b575bee2aef07e9c26e8070096fbe84a3d4d3eb0da069b5d76db

# Ubuntu's own Git and Git LFS packages, so Git follows Ubuntu's updates for
# this release and every package's license file ships in
# /usr/share/doc/<package>/copyright. Ubuntu bases ship a default `ubuntu` user
# at uid 1000; replace it with the non-root `swale` user the container runs as.
RUN apt-get update \
 && apt-get install -y --no-install-recommends git git-lfs openssh-client ca-certificates \
 && rm -rf /var/lib/apt/lists/* \
 && git lfs install --system \
 && (userdel --remove ubuntu || true) && useradd --create-home --uid 1000 swale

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
LABEL org.opencontainers.image.description="Git with LFS and non-interactive token auth for Swale workflows. Backs the git-clone task."
LABEL org.opencontainers.image.source="https://github.com/swaleio/task-definitions"
LABEL org.opencontainers.image.documentation="https://github.com/swaleio/task-definitions/blob/main/images/git/README.md"
LABEL org.opencontainers.image.licenses="GPL-2.0-only"
