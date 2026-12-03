#!/bin/bash
# Entry point for the swale-built `gemini-cli` image backing the gemini-cli
# task. It runs Gemini CLI once, unattended, in the caller's directory, and
# publishes its final answer as the `result` output. Every setting comes from
# the task's INPUT_* environment variables.
set -euo pipefail

fail() {
  printf 'gemini-cli: %s\n' "$1" >&2
  exit 2
}

[ -n "${INPUT_PROMPT:-}" ] || fail "INPUT_PROMPT is required"
[ -n "${INPUT_MODEL:-}" ] || fail "INPUT_MODEL is required"
[ -n "${INPUT_DIRECTORY:-}" ] || fail "INPUT_DIRECTORY is required"
cd "$INPUT_DIRECTORY" 2>/dev/null || fail "directory '$INPUT_DIRECTORY' does not exist"

minutes="${INPUT_MAX_MINUTES:-60}"
case "$minutes" in
  '' | *[!0-9]*) fail "max_minutes must be a whole number of minutes, got '$minutes'" ;;
esac
[ "$minutes" -gt 0 ] || fail "max_minutes must be at least 1"

# Nobody is there to approve a request, so each level says up front what runs
# without asking; anything else that would ask is refused.
case "${INPUT_PERMISSION:-edit}" in
  read) set -- --approval-mode default ;;
  edit) set -- --approval-mode auto_edit ;;
  full) set -- --approval-mode yolo ;;
  *) fail "permission must be read, edit or full, got '$INPUT_PERMISSION'" ;;
esac

if [ -n "${INPUT_API_KEY:-}" ]; then
  export GEMINI_API_KEY="$INPUT_API_KEY"
fi
unset INPUT_API_KEY

# Run unattended, the CLI refuses a folder nobody has marked as trusted, so the
# directory is trusted for this run. The prompt is one argument in --prompt=,
# so nothing in it is read as an option. stdin is closed: the CLI would add
# anything on it to the prompt.
raw="$(mktemp)"
status=0
timeout --kill-after=30s "${minutes}m" \
  gemini --skip-trust --output-format json --model "$INPUT_MODEL" "$@" \
  --prompt="$INPUT_PROMPT" < /dev/null > "$raw" || status=$?

case "$status" in
  0) ;;
  124 | 137)
    printf 'gemini-cli: stopped after %s minutes (max_minutes)\n' "$minutes" >&2
    exit "$status"
    ;;
  *)
    cat "$raw" >&2
    exit "$status"
    ;;
esac

# The JSON report holds the final answer in `response`. The answer, trimmed, is
# printed, goes to result_path when the caller asked for a file, and to the
# `result` output as one JSON string, since an output is one line.
node - "$raw" <<'EOF'
const fs = require("fs");
const answer = String(JSON.parse(fs.readFileSync(process.argv[2], "utf8")).response ?? "").trim();
process.stdout.write(answer + "\n");
const { INPUT_RESULT_PATH: file, WORKFLOW_TASK_OUTPUT: output } = process.env;
if (file) {
  fs.mkdirSync(require("path").dirname(file), { recursive: true });
  fs.writeFileSync(file, answer + "\n");
}
if (output) fs.appendFileSync(output, "result=" + JSON.stringify(answer) + "\n");
EOF
