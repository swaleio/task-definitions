#!/bin/bash
# Entry point for the swale-built `opencode` image backing the opencode task. It
# runs OpenCode once, unattended, in the caller's directory, and publishes its
# final answer as the `result` output. Every setting comes from the task's
# INPUT_* environment variables.
set -euo pipefail

fail() {
  printf 'opencode: %s\n' "$1" >&2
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

# --auto approves every request nothing denies, so each level is the list of
# tools it denies. They are policies, not permissions: a repository's own
# configuration can override the user's permissions, but not its policies.
case "${INPUT_PERMISSION:-edit}" in
  read) denied='["edit:*","shell:*"]' ;;
  edit) denied='["shell:*"]' ;;
  full) denied='[]' ;;
  *) fail "permission must be read, edit or full, got '$INPUT_PERMISSION'" ;;
esac

# Without a base_url the model names its provider, as provider/model: OpenCode
# would otherwise fall back to a model of its own vendor's choosing.
if [ -z "${INPUT_BASE_URL:-}" ]; then
  case "$INPUT_MODEL" in
    ?*/?*) ;;
    *) fail "model must name its provider, as provider/model (anthropic/claude-haiku-5-5), unless base_url is set" ;;
  esac
fi

if [ -n "${INPUT_API_KEY:-}" ]; then
  export OPENCODE_PROVIDER_API_KEY="$INPUT_API_KEY"
fi
unset INPUT_API_KEY

# The user configuration, in the per-task home directory, holds the level's
# policies and the provider, which policies also make the only one OpenCode may
# use. The key stays in the environment: the configuration names the variable,
# not its value. A base_url adds a provider for any server that speaks OpenAI's
# chat completions API, serving the model by its own name.
mkdir -p "$HOME/.config/opencode"
model="$(DENIED="$denied" node - "$HOME/.config/opencode/opencode.json" <<'EOF'
const fs = require("fs");
const { INPUT_MODEL: model, INPUT_BASE_URL: baseURL, OPENCODE_PROVIDER_API_KEY: key, DENIED: denied } = process.env;
const apiKey = key ? { apiKey: "{env:OPENCODE_PROVIDER_API_KEY}" } : {};
const config = {};
let selected = model;
if (baseURL) {
  config.providers = {
    custom: {
      name: "Custom",
      package: "@opencode/ai/providers/openai-compatible",
      settings: { baseURL, ...apiKey },
      models: { [model]: { name: model } },
    },
  };
  selected = "custom/" + model;
} else if (key) {
  config.providers = { [model.split("/")[0]]: { settings: apiKey } };
}
config.policies = [
  { action: "provider.use", resource: "*", effect: "deny" },
  { action: "provider.use", resource: selected.split("/")[0], effect: "allow" },
  ...JSON.parse(denied).map((resource) => ({ action: "tool.use", resource, effect: "deny" })),
];
fs.writeFileSync(process.argv[2], JSON.stringify(config, null, 2) + "\n");
process.stdout.write(selected);
EOF
)"

# --standalone keeps the run in this process rather than a shared background
# server. The prompt is one argument, after --, so nothing in it is read as an
# option. stdin is closed: there is no one to type an answer.
answer="$(mktemp)"
status=0
timeout --kill-after=30s "${minutes}m" \
  opencode run --standalone --auto --model "$model" -- "$INPUT_PROMPT" \
  < /dev/null > "$answer" || status=$?

case "$status" in
  0) ;;
  124 | 137)
    cat "$answer" >&2
    printf 'opencode: stopped after %s minutes (max_minutes)\n' "$minutes" >&2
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
