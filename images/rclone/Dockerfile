FROM ubuntu:26.04@sha256:d66b366dac61b575bee2aef07e9c26e8070096fbe84a3d4d3eb0da069b5d76db

# Ubuntu supplies the system around rclone, and each of its packages' license
# file ships in /usr/share/doc/<package>/copyright. Ubuntu bases ship a default
# `ubuntu` user at uid 1000; replace it with the non-root `swale` user the
# container runs as.
RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates \
 && rm -rf /var/lib/apt/lists/* \
 && (userdel --remove ubuntu || true) && useradd --create-home --uid 1000 swale

# rclone's own release build, from rclone's image, because Ubuntu's package is
# years behind. The binary is self-contained, so it needs nothing from the base.
COPY --from=rclone/rclone:1.76.0@sha256:7cbeec24a44f206067597c0368be4de90ae19a64d5113c7d1938bd737a81e466 /usr/local/bin/rclone /usr/local/bin/rclone

# rclone's release build ships no license file, so the image carries rclone's
# own, taken from its repository at that release. sddl, an LGPL-3.0 Go module
# built into rclone, gets its license unchanged from the module at the version
# rclone builds in, beside the GPL-3.0 text the LGPL builds on.
COPY third-party-licenses/ /usr/share/licenses/

# The entrypoint maps task inputs to rclone's remote-config env vars before
# running `rclone copy`.
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

# The version of the tool this image is built around. Publishing tags the image
# with it, adding -r1, -r2, ... when that version is already published.
RUN rclone version | head -n 1 | cut -d' ' -f2 | sed 's/^v//' > /usr/share/swale-image-version
USER swale
WORKDIR /mnt/workspace
ENTRYPOINT ["/entrypoint.sh"]

# Per-image OCI metadata, and the single source of truth for it. The publish
# workflow reads the title and description out of this file and feeds them to
# docker/metadata-action, because a build --label always overrides a Dockerfile
# LABEL - without that the generated repository-wide description would win.
# The description also becomes the Docker Hub short description, which the
# registry does not read from labels at all.
LABEL org.opencontainers.image.title="rclone"
LABEL org.opencontainers.image.description="rclone with credential mapping for Swale workflows. Backs the rclone-copy task."
LABEL org.opencontainers.image.source="https://github.com/swaleio/task-definitions"
LABEL org.opencontainers.image.documentation="https://github.com/swaleio/task-definitions/blob/main/images/rclone/README.md"
LABEL org.opencontainers.image.licenses="MIT"
