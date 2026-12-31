FROM ubuntu:26.04@sha256:a8417def3fc37c2d8cf513fe69ef871d415a45a27847779fae461c5047710edd AS licenses

# Canonical names this image after the Squid its Ubuntu release first shipped,
# and keeps the name when it updates Squid. The version recorded below is the one
# inside.
FROM ubuntu/squid:7.2-26.04@sha256:65ccfec8d159c3b2b2403aa9bb9ff8c011755c4d4a27049e7c56ffda5c9a5c65

# The base keeps its packages' copyright files but not the license texts those
# files point to.
COPY --from=licenses /usr/share/common-licenses/ /usr/share/common-licenses/

COPY squid.conf /etc/swale/squid.conf
COPY --chmod=755 entrypoint.sh /usr/local/bin/entrypoint.sh

# The version of the tool this image is built around. Publishing tags the image
# with it, adding -r1, -r2, ... when that version is already published.
USER root
RUN squid-gnutls -v | awk 'NR == 1 { print $NF }' > /usr/share/swale-image-version \
 && test -s /usr/share/swale-image-version

# The base's own non-root user.
USER _daemon_
WORKDIR /mnt/workspace
EXPOSE 3128

# The base starts Squid through Pebble, a service manager that needs a writable
# directory of its own; the entrypoint runs Squid directly.
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]

# Per-image OCI metadata, and the single source of truth for it. The publish
# workflow reads the title and description out of this file and feeds them to
# docker/metadata-action, because a build --label always overrides a Dockerfile
# LABEL - without that the generated repository-wide description would win.
# The description also becomes the Docker Hub short description, which the
# registry does not read from labels at all.
LABEL org.opencontainers.image.title="Squid"
LABEL org.opencontainers.image.description="An HTTP proxy for Swale workflows that allows only the hosts you list, built on Squid."
LABEL org.opencontainers.image.source="https://github.com/swaleio/task-definitions"
LABEL org.opencontainers.image.documentation="https://github.com/swaleio/task-definitions/blob/main/images/squid/README.md"
LABEL org.opencontainers.image.licenses="GPL-2.0-or-later"
