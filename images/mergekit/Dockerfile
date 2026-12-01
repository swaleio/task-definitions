FROM pytorch/pytorch:2.14.1-cuda13.0-cudnn9-runtime@sha256:3c0b174a1339193a5bcc4b37d737c9f5ca3c4782a2293d3888e4271367eddf44

# mergekit and the Hugging Face stack it loads models with, version-pinned in
# requirements.txt at the versions the trl image uses. torch/CUDA come from the
# base image and are not reinstalled here. The base marks its system Python
# externally managed (PEP 668), so pip refuses to install without this. The
# container is the environment here, so there is no separate virtualenv to
# protect.
COPY requirements.txt /tmp/requirements.txt
RUN pip install --no-cache-dir --break-system-packages -r /tmp/requirements.txt \
 && rm /tmp/requirements.txt \
 && (userdel --remove ubuntu || true) && useradd --create-home --uid 1000 swale

# mergekit is licensed under the GNU LGPL 3.0, which is a set of additional
# permissions on top of the GNU GPL 3.0, so the image carries both texts beside
# the source the wheel installs. mergekit is installed unmodified.
RUN mkdir -p /usr/share/licenses/mergekit \
 && cp "$(python3 -c "import importlib.metadata as m; print(m.distribution('mergekit').locate_file('mergekit-' + m.version('mergekit') + '.dist-info/licenses/LICENSE'))")" /usr/share/licenses/mergekit/LGPL-3.0.txt \
 && cp /usr/share/common-licenses/GPL-3 /usr/share/licenses/mergekit/GPL-3.0.txt

# python-etcd ships no license file in its package, so the image carries the
# project's license, taken from its repository.
# PyTorch has Intel's Math Kernel Library built in but ships no license text for
# it, so the image also carries Intel's, taken unchanged from Intel's mkl
# package at the version PyTorch reports.
COPY third-party-licenses/ /usr/share/licenses/

# Loading models from the Hub reports usage to huggingface.co unless this is set.
ENV HF_HUB_DISABLE_TELEMETRY=1

# No ENTRYPOINT: the PyTorch base leaves it unset, so a task definition's
# exec.args are the full command line (`mergekit-yaml <config> <out>`).

# The version of the tool this image is built around. Publishing tags the image
# with it, adding -r1, -r2, ... when that version is already published.
RUN python3 -c "import importlib.metadata as m; print(m.version('mergekit').split('+')[0])" > /usr/share/swale-image-version
USER swale
WORKDIR /mnt/workspace

# Per-image OCI metadata, and the single source of truth for it. The publish
# workflow reads the title and description out of this file and feeds them to
# docker/metadata-action, because a build --label always overrides a Dockerfile
# LABEL - without that the generated repository-wide description would win.
# The description also becomes the Docker Hub short description, which the
# registry does not read from labels at all.
LABEL org.opencontainers.image.title="mergekit"
LABEL org.opencontainers.image.description="mergekit model merging on PyTorch CUDA for Swale tasks. Backs the mergekit task."
LABEL org.opencontainers.image.source="https://github.com/swaleio/task-definitions"
LABEL org.opencontainers.image.documentation="https://github.com/swaleio/task-definitions/blob/main/images/mergekit/README.md"
LABEL org.opencontainers.image.licenses="LGPL-3.0-only"
