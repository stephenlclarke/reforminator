#!/usr/bin/env bash
set -euo pipefail

# USAGE:
#   make_docs.sh OUTPUT_PATH HOSTING_BASE_PATH
#
# Builds Reform's DocC archive as a static GitHub Pages site. Set
# DOCS_REPOSITORY to owner/repository and DOCS_SOURCE_REFERENCE to a commit or
# branch to configure source links.

readonly SELF_PATH="${BASH_SOURCE[0]:-$0}"
SCRIPT_NAME="$(basename "$SELF_PATH")"
readonly SCRIPT_NAME

# Print command usage.
usage() {
  printf 'usage: %s OUTPUT_PATH HOSTING_BASE_PATH\n' "$SCRIPT_NAME"
}

# Print an error message to stderr.
error() {
  printf 'error: %s\n' "$*" >&2
}

# Require a command used by the documentation build.
need() {
  local command_name="$1"

  if ! command -v "$command_name" >/dev/null 2>&1; then
    error "$command_name is required"
    exit 1
  fi
}

# Build the static DocC site and its root redirect.
main() {
  if (( $# == 1 )) && [[ "$1" == "-h" || "$1" == "--help" ]]; then
    usage
    return 0
  fi

  if (( $# != 2 )); then
    usage >&2
    return 2
  fi

  need swift

  local output_path="$1"
  local hosting_base_path="$2"
  local scratch_path="${DOCS_SCRATCH_PATH:-.build/docc}"
  local repository_root
  local repository_slug="${DOCS_REPOSITORY:-stephenlclarke/reforminator}"
  local source_reference="${DOCS_SOURCE_REFERENCE:-${GITHUB_SHA:-main}}"
  repository_root="$(cd "$(dirname "$SELF_PATH")/.." && pwd -P)"
  mkdir -p "$output_path"

  swift package \
    --disable-automatic-resolution \
    -Xswiftc -warnings-as-errors \
    --scratch-path "$scratch_path" \
    --allow-writing-to-directory "$output_path" \
    generate-documentation \
    --target Reform \
    --output-path "$output_path" \
    --disable-indexing \
    --transform-for-static-hosting \
    --hosting-base-path "$hosting_base_path" \
    --source-service github \
    --source-service-base-url \
    "https://github.com/$repository_slug/blob/$source_reference" \
    --checkout-path "$repository_root"

  printf '{}\n' >"$output_path/theme-settings.json"
  printf '%s\n' \
    '<!DOCTYPE html>' \
    '<html lang="en-GB">' \
    '<head><meta charset="utf-8"><title>Reform documentation</title>' \
    '<meta http-equiv="refresh" content="0; url=./documentation/reform/"></head>' \
    '<body><a href="./documentation/reform/">Open the Reform documentation.</a></body>' \
    '</html>' >"$output_path/index.html"
}

main "$@"
