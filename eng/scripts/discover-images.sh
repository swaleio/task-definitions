#!/usr/bin/env bash
# Decides which images a run must build and whose Docker Hub description it must
# refresh. Run it directly to see what a push would do:
#
#   eng/scripts/discover-images.sh "" <before-sha> <head-sha>
#
# For a pull request, <before-sha> is the base it targets.
#
# The two are independent concerns. A README is not part of the build, and the
# description label changes nothing the image runs, so changing either must not
# rebuild gigabytes: it refreshes the description. Any other Dockerfile change
# rebuilds the image. A commit doing both gets both, the description once the
# build is done.
set -euo pipefail

requested="${1:-}"
before="${2:-}"
head_sha="${3:-}"

# A deleted image still shows up in the diff, but has no directory left to
# build from or describe. Without this it reaches the matrix and the build
# fails on a context that is not there -- which is what removing an image
# looks like, not a mistake worth failing a run over.
existing() {
  while read -r name; do
    if [ -n "$name" ] && [ -d "images/$name" ]; then
      printf '%s\n' "$name"
    fi
  done
}

# Emptiness is filtered inside awk rather than with grep, because grep exits 1
# when it matches nothing and would take the whole script down under pipefail.
to_json='BEGIN { ORS = ""; print "[" }
         NF { printf "%s\"%s\"", (n++ ? "," : ""), $0 }
         END { print "]" }'

if [ "$requested" = "all" ]; then
  # A release republishes every image and refreshes every description, which is
  # also how a newly added image gets its page for the first time.
  build=$(find images -mindepth 1 -maxdepth 1 -type d -exec basename {} \; | sort)
  sync="$build"
elif [ -n "$requested" ]; then
  # Named explicitly, so say plainly that it is not there rather than
  # handing docker a context that does not exist.
  if [ ! -d "images/$requested" ]; then
    echo "::error::No image directory images/$requested" >&2
    exit 1
  fi
  build="$requested"
  sync="$requested"
else
  # workflow_dispatch carries no "before" commit, so fall back to the previous
  # commit for the documented changed-since-last-push behavior. Three dots diff
  # from where the two meet, so a pull request whose base has moved on sees only
  # its own changes.
  [ -n "$before" ] || before=$(git rev-parse HEAD^)
  changed=$(git diff --name-only "$before...$head_sha" -- images/)
  # Comment-only changes rebuild nothing, except a `#!` line or a Dockerfile
  # parser directive, and neither does a change to the description label
  # alone. Per file, because git 2.43's --name-only ignores -I.
  description='^LABEL org\.opencontainers\.image\.description='
  built=""
  while IFS= read -r file; do
    [ -n "$file" ] || continue
    if ! git diff --quiet -I '^[[:space:]]*#[^!]' -I '^[[:space:]]*#$' -I "$description" "$before...$head_sha" -- "$file"; then
      built+="$file"$'\n'
    fi
  done <<< "$changed"
  directives=$(git diff -U0 "$before...$head_sha" -- images/ | awk '
    /^\+\+\+ b\// { file = substr($0, 7) }
    tolower($0) ~ /^[-+]#[[:space:]]*(syntax|escape|check)[[:space:]]*=/ { print file }')
  # A Dockerfile whose description label changed, which Docker Hub shows. The
  # old side's name counts too, so a deleted file is not taken for the last one.
  described=$(git diff -U0 "$before...$head_sha" -- images/ | awk '
    /^--- a\// { file = substr($0, 7) }
    /^\+\+\+ b\// { file = substr($0, 7) }
    /^[-+]LABEL org\.opencontainers\.image\.description=/ { print file }')
  build=$(printf '%s\n%s\n' "$built" "$directives" | awk -F/ 'NF > 1 && $NF != "README.md" { print $2 }' | sort -u | existing)
  sync=$(printf '%s\n' "$changed" | awk -F/ 'NF > 1 && $NF == "README.md" { print $2 }'; printf '%s\n' "$described" | awk -F/ 'NF > 1 { print $2 }')
  sync=$(printf '%s\n' "$sync" | sort -u | existing)
fi

build_json=$(printf '%s\n' "$build" | awk "$to_json")
sync_json=$(printf '%s\n' "$sync" | awk "$to_json")

if [ -n "${GITHUB_OUTPUT:-}" ]; then
  {
    echo "build=$build_json"
    echo "sync=$sync_json"
  } >> "$GITHUB_OUTPUT"
else
  echo "build=$build_json"
  echo "sync=$sync_json"
fi
