FROM axolotlai/axolotl-base:main-base-py3.12-cu130-2.13.0@sha256:54c80b70f3cedf1c967db4e5016d7165c0dd87e812b61cf6f2d3e52a888c2070

# Axolotl's own image is this base plus one install step, which always adds the
# `optimizers` extra and with it apollo-torch, licensed for non-commercial use
# only. This image runs that same step itself and has uv leave apollo-torch out,
# so none of its files is in any layer. The base's tag fixes PyTorch 2.13.0; an
# Axolotl release that needs another PyTorch needs the base tag changed too.
# constraints.txt holds back the dependencies whose newest release breaks here.
# renovate: datasource=pypi depName=axolotl
ARG AXOLOTL_VERSION=0.21.1
COPY excludes.txt constraints.txt /tmp/
RUN uv pip uninstall --python /workspace/axolotl-venv/bin/python causal_conv1d \
 && uv pip install --python /workspace/axolotl-venv/bin/python \
      "huggingface_hub>=1.5.0" "httpx<1" "kernels-data" \
 && uv pip install --python /workspace/axolotl-venv/bin/python --no-build-isolation \
      --excludes /tmp/excludes.txt --constraints /tmp/constraints.txt \
      "axolotl[deepspeed,optimizers,ray,fla,ringmaster]==${AXOLOTL_VERSION}" \
 && uv pip install --python /workspace/axolotl-venv/bin/python \
      "cut-cross-entropy[transformers] @ git+https://github.com/axolotl-ai-cloud/ml-cross-entropy.git@26d967c838399f7422967b453e32ed099ff2789d" \
 && if uv pip show --python /workspace/axolotl-venv/bin/python apollo-torch >/dev/null 2>&1; then \
      echo "apollo-torch must not be in this image" >&2; exit 1; \
    fi \
 && rm -rf /tmp/excludes.txt /tmp/constraints.txt /root/.cache/uv

# Some packages ship no license file of their own, so the image carries each
# project's license, taken from its repository at the installed version.
# PyTorch has Intel's Math Kernel Library built in but ships no license text for
# it, so the image also carries Intel's, taken unchanged from Intel's mkl
# package at the version PyTorch reports. The NVIDIA base keeps its container
# license at /NGC-DL-CONTAINER-LICENSE; the build fails if that ever goes.
COPY third-party-licenses/ /usr/share/licenses/
RUN test -s /NGC-DL-CONTAINER-LICENSE

# The base installs its Python with uv under /root, which is mode 700, and its
# virtualenv links there, so any user but root gets "Permission denied" before
# Axolotl starts. Opening /root to traversal lets the platform's non-root user
# reach that interpreter; nothing else under /root is readable that was not
# already. Ubuntu 24.04 bases ship a default `ubuntu` user at uid 1000; replace
# it with the non-root `swale` user the container runs as.
RUN chmod 755 /root \
 && (userdel --remove ubuntu || true) && useradd --create-home --uid 1000 swale

COPY entrypoint.sh /opt/axolotl/entrypoint.sh
RUN chmod 755 /opt/axolotl/entrypoint.sh

# The version of the tool this image is built around. Publishing tags the image
# with it, adding -r1, -r2, ... when that version is already published.
RUN /workspace/axolotl-venv/bin/python -c "import importlib.metadata as m; print(m.version('axolotl').split('+')[0])" > /usr/share/swale-image-version

# Axolotl writes relative paths such as its prepared-dataset cache into the
# working directory, so it starts in the writable workspace.
USER swale
WORKDIR /mnt/workspace
ENTRYPOINT ["/opt/axolotl/entrypoint.sh"]

# Per-image OCI metadata, and the single source of truth for it. The publish
# workflow reads the title and description out of this file and feeds them to
# docker/metadata-action, because a build --label always overrides a Dockerfile
# LABEL - without that the generated repository-wide description would win.
# The description also becomes the Docker Hub short description, which the
# registry does not read from labels at all.
LABEL org.opencontainers.image.title="Axolotl"
LABEL org.opencontainers.image.description="Axolotl fine-tuning for Swale GPU tasks. Backs the axolotl-train and axolotl-merge-lora tasks."
LABEL org.opencontainers.image.source="https://github.com/swaleio/task-definitions"
LABEL org.opencontainers.image.documentation="https://github.com/swaleio/task-definitions/blob/main/images/axolotl/README.md"
LABEL org.opencontainers.image.licenses="Apache-2.0"
