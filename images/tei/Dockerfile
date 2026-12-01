FROM ghcr.io/huggingface/text-embeddings-inference:cuda-1.10.0@sha256:e120e6bfa8ed71c79dd45c88a4ec04a01eb9e71e386d134d371e753068d12673

# The vendor image sets HUGGINGFACE_HUB_CACHE=/data, which is read-only in a
# task, and PORT=80, below the ports a non-root process may bind on every
# runtime. Clear the cache location so the entrypoint chooses one under $HOME,
# and listen on 8080 unless the definition passes --port.
ENV HUGGINGFACE_HUB_CACHE= \
    PORT=8080

COPY --chmod=755 entrypoint.sh /usr/local/bin/swale-tei-entrypoint.sh

# Ubuntu 24.04 bases ship a default `ubuntu` user at uid 1000; replace it with
# the non-root `swale` user the container runs as.
RUN (userdel --remove ubuntu || true) && useradd --create-home --uid 1000 swale

# Text Embeddings Inference is licensed under the Apache License 2.0. The vendor
# image holds its router binaries without a copy of that license, so keep one
# next to the other tools' licenses. NVIDIA's license for the CUDA libraries
# comes with the base; the README names its path, so fail if it is gone.
RUN mkdir -p /usr/share/licenses/text-embeddings-inference \
 && cp /usr/share/common-licenses/Apache-2.0 /usr/share/licenses/text-embeddings-inference/Apache-2.0.txt \
 && test -s /NGC-DL-CONTAINER-LICENSE

# The version of the tool this image is built around. Publishing tags the image
# with it, adding -r1, -r2, ... when that version is already published. The
# router binaries load the CUDA driver library at start, which a build has
# only as the base's forward-compatibility copy.
RUN LD_LIBRARY_PATH="/usr/local/cuda/compat:${LD_LIBRARY_PATH}" text-embeddings-router-80 --version \
      | sed -n 's/^text-embeddings-router \([0-9.]*\)$/\1/p' > /usr/share/swale-image-version \
 && test -s /usr/share/swale-image-version
USER swale
WORKDIR /mnt/workspace

# The vendor entrypoint is ./entrypoint.sh, relative to /; the wrapper calls it
# by its full path, so the working directory can be the workspace.
ENTRYPOINT ["/usr/local/bin/swale-tei-entrypoint.sh"]

# Per-image OCI metadata, and the single source of truth for it. The publish
# workflow reads the title and description out of this file and feeds them to
# docker/metadata-action, because a build --label always overrides a Dockerfile
# LABEL - without that the generated repository-wide description would win.
# The description also becomes the Docker Hub short description, which the
# registry does not read from labels at all.
LABEL org.opencontainers.image.title="Text Embeddings Inference"
LABEL org.opencontainers.image.description="Hugging Face Text Embeddings Inference for Swale GPU runner tasks. Backs the tei-serve task."
LABEL org.opencontainers.image.source="https://github.com/swaleio/task-definitions"
LABEL org.opencontainers.image.documentation="https://github.com/swaleio/task-definitions/blob/main/images/tei/README.md"
LABEL org.opencontainers.image.licenses="Apache-2.0"
