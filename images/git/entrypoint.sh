#!/bin/sh
set -e

# Optional HTTPS token auth: derive the host from the repo URL and store a
# credential. INPUT_* env vars are injected by the platform from task inputs.
if [ -n "$INPUT_GIT_TOKEN" ]; then
  host=$(printf '%s' "$INPUT_REPOSITORY_URL" | sed -E 's#^https?://([^/]+)/.*#\1#')
  git config --global credential.helper store
  printf 'https://oauth2:%s@%s\n' "$INPUT_GIT_TOKEN" "$host" > "$HOME/.git-credentials"
fi
git config --global --add safe.directory '*'

# A requested revision is fetched rather than cloned: `git clone --branch` takes
# only branches and tags, and exec.args cannot drop `--branch` when the input is
# empty. A branch, a tag or a full commit SHA is fetched at depth 1 and checked
# out detached. With no revision, the git command from exec.args runs as is.
if [ "$1" = "clone" ] && [ -n "$INPUT_REVISION" ]; then
  if [ -e "$INPUT_DEST" ] && [ -n "$(ls -A "$INPUT_DEST")" ]; then
    printf "fatal: destination path '%s' already exists and is not an empty directory.\n" "$INPUT_DEST" >&2
    exit 128
  fi
  git init --quiet "$INPUT_DEST"
  git -C "$INPUT_DEST" remote add origin "$INPUT_REPOSITORY_URL"
  git -C "$INPUT_DEST" fetch --depth=1 origin "$INPUT_REVISION"
  git -C "$INPUT_DEST" checkout --quiet --detach FETCH_HEAD
else
  git "$@"
fi

# Emit the declared `commit_sha` output after a clone, for downstream tasks.
# INPUT_DEST is the full consumer-supplied clone path; resolve the repo from it.
if [ "$1" = "clone" ] && [ -n "$WORKFLOW_TASK_OUTPUT" ] && [ -n "$INPUT_DEST" ]; then
  if [ -d "$INPUT_DEST/.git" ]; then
    printf 'commit_sha=%s\n' "$(git -C "$INPUT_DEST" rev-parse HEAD)" >> "$WORKFLOW_TASK_OUTPUT"
  fi
fi
