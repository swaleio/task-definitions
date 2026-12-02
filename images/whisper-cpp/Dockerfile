# whisper.cpp publishes no image tagged by release, so this one compiles a
# release from source. Both stages use the CUDA 13.0 line, which Swale's GPU
# nodes run.
FROM nvidia/cuda:13.5.0-devel-ubuntu24.04@sha256:d3fa71793540a2b76ab227ee00016e754da2758b7a51b49bc8a72543af5a8bc2 AS build

# renovate: datasource=github-releases depName=ggml-org/whisper.cpp
ARG WHISPER_CPP_VERSION=1.9.6

RUN apt-get update \
 && apt-get install -y --no-install-recommends git cmake build-essential ca-certificates \
 && rm -rf /var/lib/apt/lists/*

RUN git clone --depth 1 --branch "v${WHISPER_CPP_VERSION}" https://github.com/ggml-org/whisper.cpp /src

# GGML_BACKEND_DL builds the CUDA and CPU backends as modules that whisper-cli
# loads at start, so a node without a GPU falls back to the CPU backend instead
# of failing to load the CUDA libraries. GGML_CPU_ALL_VARIANTS builds the CPU
# backend for each instruction set and loads the best one the CPU supports. The
# CUDA architectures cover the A100 (80) and H100 (90) and the consumer cards
# between them. The build has no GPU, so the linker resolves the CUDA driver API
# against the stub library. WHISPER_BUILD_IS_DEV=OFF is upstream's switch for a
# build from a release tag, which otherwise reports its version as <version>-dev.
WORKDIR /src
RUN cmake -B build \
      -DCMAKE_BUILD_TYPE=Release \
      -DWHISPER_BUILD_IS_DEV=OFF \
      -DGGML_CUDA=ON \
      -DGGML_BACKEND_DL=ON \
      -DGGML_CPU_ALL_VARIANTS=ON \
      -DGGML_NATIVE=OFF \
      -DCMAKE_CUDA_ARCHITECTURES="80;86;89;90" \
      -DWHISPER_BUILD_TESTS=OFF \
      -DWHISPER_BUILD_SERVER=OFF \
      -DCMAKE_INSTALL_PREFIX=/opt/whisper.cpp \
      -DCMAKE_INSTALL_RPATH=/opt/whisper.cpp/lib \
 && LIBRARY_PATH=/usr/local/cuda/lib64/stubs cmake --build build -j"$(nproc)" \
 && cmake --install build \
 && cp build/bin/libggml-*.so /opt/whisper.cpp/bin/ \
 && cp LICENSE /opt/whisper.cpp/LICENSE

FROM nvidia/cuda:13.5.0-runtime-ubuntu24.04@sha256:ba4d4e8475ced890fb26f9661daf8dae7cce9827613682eb8b8379c5ecd94eba

COPY --from=build /opt/whisper.cpp /opt/whisper.cpp
ENV PATH=/opt/whisper.cpp/bin:$PATH

# The CPU backends use OpenMP, whose runtime the CUDA runtime base lacks.
# Ubuntu 24.04 bases ship a default `ubuntu` user at uid 1000; replace it with
# the non-root `swale` user the container runs as. NVIDIA's license for the
# CUDA libraries comes with the base; the README names its path, so fail if it
# is gone.
RUN apt-get update \
 && apt-get install -y --no-install-recommends libgomp1 \
 && rm -rf /var/lib/apt/lists/* \
 && (userdel --remove ubuntu || true) && useradd --create-home --uid 1000 swale \
 && test -s /NGC-DL-CONTAINER-LICENSE

# The CUDA base's entrypoint prints NVIDIA's banner before every command. Reset
# it to empty so a task definition's exec.args are the full command line
# (`whisper-cli --model <model> --file <audio> ...`).
ENTRYPOINT []
# The version of the tool this image is built around. Publishing tags the image
# with it, adding -r1, -r2, ... when that version is already published.
RUN whisper-cli --version | sed -n 's/^whisper.cpp version: \([0-9.]*\).*/\1/p' > /usr/share/swale-image-version \
 && test -s /usr/share/swale-image-version
USER swale
WORKDIR /mnt/workspace

# Per-image OCI metadata, and the single source of truth for it. The publish
# workflow reads the title and description out of this file and feeds them to
# docker/metadata-action, because a build --label always overrides a Dockerfile
# LABEL - without that the generated repository-wide description would win.
# The description also becomes the Docker Hub short description, which the
# registry does not read from labels at all.
LABEL org.opencontainers.image.title="whisper.cpp"
LABEL org.opencontainers.image.description="whisper.cpp speech-to-text with CUDA and CPU backends for Swale tasks. Backs the whisper-cpp task."
LABEL org.opencontainers.image.source="https://github.com/swaleio/task-definitions"
LABEL org.opencontainers.image.documentation="https://github.com/swaleio/task-definitions/blob/main/images/whisper-cpp/README.md"
LABEL org.opencontainers.image.licenses="MIT"
