#!/usr/bin/env bash
# Write a version into every plugin.json under a directory.
# Usage: scripts/stamp-version.sh <version> <dir>
set -euo pipefail
version="${1:?version}"; dir="${2:?dir}"

shopt -s nullglob
manifests=("$dir"/*/.claude-plugin/plugin.json)
[ ${#manifests[@]} -gt 0 ] || { echo "stamp-version: no plugin.json under $dir" >&2; exit 1; }

for f in "${manifests[@]}"; do
  grep -qE '"version": "[^"]*"' "$f" || { echo "stamp-version: no version field in $f" >&2; exit 1; }
  sed -i -E "s/\"version\": \"[^\"]*\"/\"version\": \"${version}\"/" "$f"
  echo "stamp-version: $f -> $version"
done
