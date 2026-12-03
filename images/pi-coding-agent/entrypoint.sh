#!/bin/bash
# Entry point for the swale-built `pi-coding-agent` image backing the
# pi-coding-agent task. It runs Pi once, unattended, in the caller's directory,
# and publishes its final answer as the `result` output. Every setting comes
# from the task's INPUT_* environment variables.
set -euo pipefail

fail() {
  printf 'pi-coding-agent: %s\n' "$1" >&2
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

# Pi asks for no approvals, so each level is the set of tools it gets. Only full
# also loads the extensions and settings a repository brings in its .pi folder,
# which can run code.
case "${INPUT_PERMISSION:-edit}" in
  read) set -- --tools read,grep,find,ls --no-approve ;;
  edit) set -- --tools read,grep,find,ls,edit,write --no-approve ;;
  full) set -- --tools read,grep,find,ls,edit,write,bash --approve ;;
  *) fail "permission must be read, edit or full, got '$INPUT_PERMISSION'" ;;
esac

# Without a base_url the model names its provider, as provider/model, and Pi
# reads that provider's key. A base_url adds a provider for any server that
# speaks OpenAI's chat completions API, serving the model by its own name; its
# configuration names the key's variable, not its value.
if [ -n "${INPUT_API_KEY:-}" ]; then
  export PI_PROVIDER_API_KEY="$INPUT_API_KEY"
fi
unset INPUT_API_KEY
if [ -n "${INPUT_BASE_URL:-}" ]; then
  mkdir -p "$HOME/.pi/agent"
  node - "$HOME/.pi/agent/models.json" <<'EOF'
const fs = require("fs");
const { INPUT_MODEL: id, INPUT_BASE_URL: baseUrl, PI_PROVIDER_API_KEY: key } = process.env;
const custom = { baseUrl, api: "openai-completions", apiKey: key ? "$PI_PROVIDER_API_KEY" : "none", models: [{ id }] };
fs.writeFileSync(process.argv[2], JSON.stringify({ providers: { custom } }, null, 2) + "\n");
EOF
  set -- "$@" --provider custom
else
  case "$INPUT_MODEL" in
    ?*/?*) ;;
    *) fail "model must name its provider, as provider/model (anthropic/claude-haiku-5-5), unless base_url is set" ;;
  esac
  if [ -n "${PI_PROVIDER_API_KEY:-}" ]; then
    set -- "$@" --api-key "$PI_PROVIDER_API_KEY"
  fi
fi

# The prompt is one argument, after --, so nothing in it is read as an option.
# stdin is closed: there is no one to type an answer.
answer="$(mktemp)"
status=0
timeout --kill-after=30s "${minutes}m" \
  pi --print --no-session --model "$INPUT_MODEL" "$@" -- "$INPUT_PROMPT" \
  < /dev/null > "$answer" || status=$?

case "$status" in
  0) ;;
  124 | 137)
    cat "$answer" >&2
    printf 'pi-coding-agent: stopped after %s minutes (max_minutes)\n' "$minutes" >&2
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
