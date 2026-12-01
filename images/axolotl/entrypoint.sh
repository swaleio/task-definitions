#!/bin/sh
# Axolotl's own image runs every command through scripts/uv-entrypoint.sh, which
# puts the CUDA 13 libraries of NVIDIA's Python packages on LD_LIBRARY_PATH
# before running it. That script ships with Axolotl's source, not its package,
# so this does the same through the function the package provides.
if updated="$(python -c 'import os; from axolotl.utils.cuda13 import prepend_cu13_ld_library_path; print(prepend_cu13_ld_library_path(os.environ.get("LD_LIBRARY_PATH")))' 2>/dev/null)"; then
  export LD_LIBRARY_PATH="$updated"
fi

exec "$@"
