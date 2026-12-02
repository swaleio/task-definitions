#!/bin/bash
# Entry point for the swale-built `claude-code` image backing the claude-code
# task. It runs Claude Code once, unattended, in the caller's directory, and
# publishes its final answer as the `result` output. Every setting comes from
# the task's INPUT_* environment variables.
set -euo pipefail

fail() {
  printf 'claude-code: %s\n' "$1" >&2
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
  read) set -- --permission-mode manual --permission-prompts none ;;
  edit) set -- --permission-mode acceptEdits --permission-prompts none ;;
  full) set -- --permission-mode bypassPermissions ;;
  *) fail "permission must be read, edit or full, got '$INPUT_PERMISSION'" ;;
esac

# Set only when given, so any other way of signing in that the run's
# environment provides keeps working.
if [ -n "${INPUT_API_KEY:-}" ]; then
  export ANTHROPIC_API_KEY="$INPUT_API_KEY"
fi
if [ -n "${INPUT_BASE_URL:-}" ]; then
  export ANTHROPIC_BASE_URL="$INPUT_BASE_URL"
fi
unset INPUT_API_KEY

# The prompt is one argument, after --, so nothing in it is read as an option.
# stdin is closed: there is no one to type an answer.
answer="$(mktemp)"
status=0
timeout --kill-after=30s "${minutes}m" \
  claude --print --output-format text --no-session-persistence \
  --model "$INPUT_MODEL" "$@" -- "$INPUT_PROMPT" < /dev/null > "$answer" || status=$?

case "$status" in
  0) ;;
  124 | 137)
    cat "$answer" >&2
    printf 'claude-code: stopped after %s minutes (max_minutes)\n' "$minutes" >&2
    exit "$status"
    ;;
  *)
    cat "$answer" >&2
    exit "$status"
    ;;
esac

# The answer, trimmed, is printed, goes to result_path when the caller asked
# for a file, and goes to the `result` output as one JSON string, since an
# output is one line.
node - "$answer" <<'EOF'
const fs = require("fs");
const answer = fs.readFileSync(process.argv[2], "utf8").trim();
process.stdout.write(answer + "\n");
const { INPUT_RESULT_PATH: file, WORKFLOW_TASK_OUTPUT: output } = process.env;
if (file) {
  fs.mkdirSync(require("path").dirname(file), { recursive: true });
  fs.writeFileSync(file, answer + "\n");
}
if (output) fs.appendFileSync(output, "result=" + JSON.stringify(answer) + "\n");
EOF
