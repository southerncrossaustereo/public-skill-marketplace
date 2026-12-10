#!/usr/bin/env bash
# Check content for organisation-identifying details and secrets before it
# becomes public. Used by the git hooks in .githooks/ and by CI.
#
# Usage:
#   scripts/leak-check.sh staged             added lines in the index (pre-commit)
#   scripts/leak-check.sh msgfile <file>     one commit message (commit-msg)
#   scripts/leak-check.sh tree [<rev>]       every text line in a commit (default HEAD)
#   scripts/leak-check.sh messages <revs>    messages of commits in a rev-list range
#
# Private denylist (required; the check fails closed without it):
#   LEAK_DENYLIST       the patterns themselves (CI: an Actions secret), or
#   LEAK_DENYLIST_FILE  a file holding them (local hooks)
# Allowed text: .leak-allow at the repo root.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(git rev-parse --show-toplevel)"

if [ -n "${LEAK_DENYLIST:-}" ]; then
  patterns="$LEAK_DENYLIST"
elif [ -n "${LEAK_DENYLIST_FILE:-}" ] && [ -r "$LEAK_DENYLIST_FILE" ]; then
  patterns="$(cat "$LEAK_DENYLIST_FILE")"
else
  echo "leak-check: no denylist (set LEAK_DENYLIST or LEAK_DENYLIST_FILE). Refusing to pass without it." >&2
  exit 2
fi
if ! grep -qvE '^\s*(#|$)' <<<"$patterns"; then
  echo "leak-check: the denylist has no patterns. Refusing to pass with an empty list." >&2
  exit 2
fi

# .leak-allow is skipped: its entries are patterns, which don't match their own
# text. Changes to it are reviewed in PRs, and gitleaks still scans it.
staged() {
  git diff --cached -U0 --no-color --no-ext-diff -- . ':!.leak-allow' | awk '
    /^\+\+\+ / { file = substr($0, 7); next }
    /^@@ /     { split($3, a, ","); line = substr(a[1], 2); next }
    /^\+/      { print file ":" line "\t" substr($0, 2); line++ }'
}

tree() {
  git grep --null -n -I -e '' "${1:-HEAD}" -- . ':!.leak-allow' \
    | perl -ne 'chomp; my ($f, $n, $t) = split /\0/, $_, 3; $f =~ s/^[^:]+://; print "$f:$n\t$t\n"'
}

messages() {
  local c
  for c in $(git rev-list "$@"); do
    git log -1 --format=%B "$c" | sed "s/^/commit ${c:0:8}\t/"
  done
}

msgfile() {
  grep -v '^#' "$1" | sed 's/^/commit message\t/'
}

mode="${1:-}"; shift || true
case "$mode" in
  staged)   input="$(staged)" ;;
  tree)     input="$(tree "$@")" ;;
  messages) input="$(messages "$@")" ;;
  msgfile)  input="$(msgfile "$1")" ;;
  *) sed -n '2,15p' "$0" >&2; exit 2 ;;
esac

[ -n "$input" ] || exit 0
if ! LEAK_DENYLIST_PATTERNS="$patterns" LEAK_ALLOW_FILE="$root/.leak-allow" \
     perl "$here/leak-match.pl" <<<"$input"; then
  echo >&2
  echo "leak-check: the lines above look organisation-specific or secret. Replace them with" >&2
  echo "placeholders (<org>, example.com, 192.0.2.x). If one is genuinely public, add an" >&2
  echo "exact pattern for it to .leak-allow in the same change." >&2
  exit 1
fi
