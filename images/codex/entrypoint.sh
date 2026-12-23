#!/bin/bash
# Entry point for the swale-built `codex` image. It runs
# Codex CLI once, unattended, in the caller's directory, and publishes its final
# answer as the `result` output. Every setting comes from the task's INPUT_*
# environment variables.
set -euo pipefail

fail() {
  printf 'codex: %s\n' "$1" >&2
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

# Codex has no level that edits files without running commands: its
# workspace-write sandbox also runs them, kept to the directory and offline.
case "${INPUT_PERMISSION:-edit}" in
  read) set -- --sandbox read-only ;;
  edit) set -- --sandbox workspace-write ;;
  full) set -- --dangerously-bypass-approvals-and-sandbox ;;
  *) fail "permission must be read, edit or full, got '$INPUT_PERMISSION'" ;;
esac

if [ -n "${INPUT_API_KEY:-}" ]; then
  export CODEX_API_KEY="$INPUT_API_KEY"
fi
unset INPUT_API_KEY

# A base_url adds a provider for any server that speaks OpenAI's Responses API.
# The URL goes into a TOML string, so it may not hold quotes or backslashes.
if [ -n "${INPUT_BASE_URL:-}" ]; then
  case "$INPUT_BASE_URL" in
    http://* | https://*) ;;
    *) fail "base_url must start with http:// or https://" ;;
  esac
  case "$INPUT_BASE_URL" in
    *'"'* | *\\* | *[[:space:]]*) fail "base_url may not contain quotes, backslashes or spaces" ;;
  esac
  provider="name = \"custom\", base_url = \"$INPUT_BASE_URL\", wire_api = \"responses\""
  if [ -n "${CODEX_API_KEY:-}" ]; then
    provider="$provider, env_key = \"CODEX_API_KEY\""
  fi
  set -- "$@" -c "model_providers.custom={ $provider }" -c model_provider=custom
fi

# The prompt is one argument, after --, so nothing in it is read as an option.
# stdin is closed: Codex would otherwise wait to read it as more context. The
# final answer is written to a file; progress goes to the log. Nobody is there
# to approve a request, so Codex never asks: the sandbox chosen above is what
# limits it. Feature flag lookups and plugins are off because both contact
# OpenAI or GitHub on every run, even when base_url names another server.
answer="$(mktemp)"
status=0
timeout --kill-after=30s "${minutes}m" \
  codex exec --ephemeral --skip-git-repo-check --color never \
  --disable statsig_gates --disable plugins \
  -c analytics.enabled=false -c feedback.enabled=false -c approval_policy=never \
  --model "$INPUT_MODEL" --output-last-message "$answer" "$@" -- "$INPUT_PROMPT" \
  < /dev/null > /dev/null || status=$?

case "$status" in
  0) ;;
  124 | 137)
    cat "$answer" >&2
    printf 'codex: stopped after %s minutes (max_minutes)\n' "$minutes" >&2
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
