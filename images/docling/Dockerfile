FROM pytorch/pytorch:2.14.1-cuda13.0-cudnn9-runtime@sha256:3c0b174a1339193a5bcc4b37d737c9f5ca3c4782a2293d3888e4271367eddf44

# Docling, version-pinned in requirements.txt. torch and torchvision come from
# the base image, CUDA builds that also run on a CPU; the install is held to
# them so pip does not swap in other builds. The base marks its system Python
# externally managed (PEP 668), so pip refuses to install without this. The
# container is the environment here, so there is no separate virtualenv to
# protect.
COPY requirements.txt /tmp/requirements.txt
RUN python3 -c "import importlib.metadata as m; print('\n'.join(f'{n}=={m.version(n)}' for n in ('torch', 'torchvision')))" > /tmp/base-constraints.txt \
 && pip install --no-cache-dir --break-system-packages -c /tmp/base-constraints.txt -r /tmp/requirements.txt \
 && rm /tmp/requirements.txt /tmp/base-constraints.txt \
 && (userdel --remove ubuntu || true) && useradd --create-home --uid 1000 swale

# The models Docling downloads by default, fetched once at build time so a task
# starts without downloading them: page layout, table structure and the
# RapidOCR text recognizer its standard pipeline runs, the picture classifier
# and code and formula model its enrichment options run, and the form field
# classifier its form field extraction runs.
# DOCLING_ARTIFACTS_PATH points Docling at them. They keep their own licenses,
# listed in NOTICE.md with their texts.
ENV DOCLING_ARTIFACTS_PATH=/opt/docling/models
COPY NOTICE.md licenses/ /usr/share/licenses/docling-models/
RUN docling-tools models download --output-dir "$DOCLING_ARTIFACTS_PATH" \
 && chmod -R a+rX "$DOCLING_ARTIFACTS_PATH" \
 && cp /usr/share/common-licenses/Apache-2.0 /usr/share/licenses/docling-models/Apache-2.0.txt \
 && chmod -R u=rwX,go=rX /usr/share/licenses/docling-models

# latex2mathml and python-etcd ship no license file in their packages, so the
# image carries each project's license, taken from its repository.
# PyTorch has Intel's Math Kernel Library built in but ships no license text for
# it, so the image also carries Intel's, taken unchanged from Intel's mkl
# package at the version PyTorch reports.
COPY third-party-licenses/ /usr/share/licenses/

# Loading models from the Hub reports usage to huggingface.co unless this is set.
ENV HF_HUB_DISABLE_TELEMETRY=1

# Transformers otherwise downloads compute kernels from the Hugging Face Hub
# when it loads a model, code that no pin in this image covers.
ENV USE_HUB_KERNELS=NO

# No ENTRYPOINT: the PyTorch base leaves it unset, so a task definition's
# exec.args are the full command line (`docling <source> --output <dir> ...`).

# The version of the tool this image is built around. Publishing tags the image
# with it, adding -r1, -r2, ... when that version is already published.
RUN python3 -c "import importlib.metadata as m; print(m.version('docling').split('+')[0])" > /usr/share/swale-image-version
USER swale
WORKDIR /mnt/workspace

# Per-image OCI metadata, and the single source of truth for it. The publish
# workflow reads the title and description out of this file and feeds them to
# docker/metadata-action, because a build --label always overrides a Dockerfile
# LABEL - without that the generated repository-wide description would win.
# The description also becomes the Docker Hub short description, which the
# registry does not read from labels at all.
LABEL org.opencontainers.image.title="Docling"
LABEL org.opencontainers.image.description="Docling document conversion with its models, on PyTorch CUDA, for Swale tasks."
LABEL org.opencontainers.image.source="https://github.com/swaleio/task-definitions"
LABEL org.opencontainers.image.documentation="https://github.com/swaleio/task-definitions/blob/main/images/docling/README.md"
LABEL org.opencontainers.image.licenses="MIT"
