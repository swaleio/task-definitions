#!/bin/bash
# Entry point for the swale-built `copilot-cli` image.
# It runs GitHub Copilot CLI once, unattended, in the caller's directory,
# and publishes its final answer as the `result` output. Every setting comes
# from the task's INPUT_* environment variables.
set -euo pipefail

fail() {
  printf 'copilot-cli: %s\n' "$1" >&2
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
# without asking; anything else that would ask is refused. Commands Copilot
# recognizes as read-only run at every level.
case "${INPUT_PERMISSION:-edit}" in
  read) set -- ;;
  edit) set -- --allow-tool=write ;;
  full) set -- --allow-all ;;
  *) fail "permission must be read, edit or full, got '$INPUT_PERMISSION'" ;;
esac

# Copilot signs in with the caller's own GitHub token. With a base_url it uses
# that model provider instead and never contacts GitHub (offline mode), with
# api_key as the provider's key.
if [ -n "${INPUT_GITHUB_TOKEN:-}" ]; then
  export COPILOT_GITHUB_TOKEN="$INPUT_GITHUB_TOKEN"
fi
if [ -n "${INPUT_BASE_URL:-}" ]; then
  export COPILOT_PROVIDER_BASE_URL="$INPUT_BASE_URL" COPILOT_OFFLINE=true
  # Copilot takes a name like gpt-oss:20b for one of OpenAI's hosted GPT models
  # and offers it their patch tool, a kind of tool that servers of the open
  # model, such as vLLM, refuse with a 400. Under a model ID it doesn't know, it
  # offers its standard edit tools; the server still gets the model's own name.
  case "$INPUT_MODEL" in
    gpt-oss*) export COPILOT_PROVIDER_MODEL_ID=custom ;;
  esac
  if [ -n "${INPUT_API_KEY:-}" ]; then
    export COPILOT_PROVIDER_API_KEY="$INPUT_API_KEY"
  fi
elif [ -n "${INPUT_API_KEY:-}" ]; then
  fail "api_key is the key for base_url's provider; sign in to GitHub with github_token"
fi
unset INPUT_API_KEY INPUT_GITHUB_TOKEN

# The prompt is one argument in --prompt=, so nothing in it is read as an
# option. stdin is closed: there is no one to type an answer. The JSON event
# stream marks which message is the agent's final answer.
events="$(mktemp)"
status=0
timeout --kill-after=30s "${minutes}m" \
  copilot --output-format json --no-ask-user --no-color --model "$INPUT_MODEL" "$@" \
  --prompt="$INPUT_PROMPT" < /dev/null > "$events" || status=$?

# On a failure, the events that report it go to the log.
report_errors() {
  node - "$events" <<'EOF' >&2 || true
const lines = require("fs").readFileSync(process.argv[2], "utf8").split("\n");
for (const line of lines) {
  try {
    const event = JSON.parse(line);
    if (/error/i.test(event.type) || event.type === "result") console.log(line);
  } catch {}
}
EOF
}

case "$status" in
  0) ;;
  124 | 137)
    report_errors
    printf 'copilot-cli: stopped after %s minutes (max_minutes)\n' "$minutes" >&2
    exit "$status"
    ;;
  *)
    report_errors
    exit "$status"
    ;;
esac

# The final answer is the last message with content. Trimmed, it is printed,
# goes to result_path when the caller asked for a file, and goes to the
# `result` output as one JSON string, since an output is one line.
node - "$events" <<'EOF'
const fs = require("fs");
let answer = "";
for (const line of fs.readFileSync(process.argv[2], "utf8").split("\n")) {
  try {
    const event = JSON.parse(line);
    if (event.type === "assistant.message" && event.data?.content?.trim()) answer = event.data.content;
  } catch {}
}
answer = answer.trim();
process.stdout.write(answer + "\n");
const { INPUT_RESULT_PATH: file, WORKFLOW_TASK_OUTPUT: output } = process.env;
if (file) {
  fs.mkdirSync(require("path").dirname(file), { recursive: true });
  fs.writeFileSync(file, answer + "\n");
}
if (output) fs.appendFileSync(output, "result=" + JSON.stringify(answer) + "\n");
EOF
