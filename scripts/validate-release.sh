#!/usr/bin/env bash
# Validate exactly what a release would publish, before anything is committed or
# tagged: export HEAD to a scratch directory, stamp the new version into it, and
# run Claude Code's validator on the marketplace and every plugin.
# Called by semantic-release (exec verifyReleaseCmd). Usage: scripts/validate-release.sh <version>
set -euo pipefail
version="${1:?version}"
claude_cli="${CLAUDE_CLI:-npx -y @anthropic-ai/claude-code@2.1.314}"
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

scratch="$(mktemp -d)"
trap 'rm -rf "$scratch"' EXIT
git archive HEAD | tar -x -C "$scratch"
"$here/stamp-version.sh" "$version" "$scratch"

$claude_cli plugin validate "$scratch"
for manifest in "$scratch"/*/.claude-plugin/plugin.json; do
  $claude_cli plugin validate "$(dirname "$(dirname "$manifest")")"
done
