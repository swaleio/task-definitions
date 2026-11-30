#!/bin/bash
# Starts Text Embeddings Inference through the vendor entrypoint, which picks the
# router binary built for the GPU it finds.
set -euo pipefail

# The vendor image keeps the Hub model cache in /data, which a task cannot write.
# Keep it in the task's home directory unless the caller chose a location.
export HUGGINGFACE_HUB_CACHE="${HUGGINGFACE_HUB_CACHE:-$HOME/.cache/huggingface/hub}"

exec /entrypoint.sh "$@"
