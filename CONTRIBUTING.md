# Contributing

This repository is **public**. A push publishes your commits immediately, before
any review, so checks run before the push as well as in CI.

## One-time setup

```bash
git config core.hooksPath .githooks
```

The hooks also need the private denylist of organisation-specific terms. It is
deliberately not in this repo, because committing it would publish the terms it
guards. Get it from the platform team and save it as
`~/.config/git-hooks/public-skill-marketplace/denylist`, or point
`LEAK_DENYLIST_FILE` at your copy. Without it the hooks refuse to pass.

Install [gitleaks](https://github.com/gitleaks/gitleaks) too, so the pre-push hook
can scan for secrets as well.

## What runs

| When | Check |
|---|---|
| `git commit` | `pre-commit`: added lines; `commit-msg`: the message |
| `git push` | `pre-push`: the full tree of every pushed commit, messages of new commits, and gitleaks |
| GitHub, on push | secret scanning with push protection |
| CI, every push and PR | `leak-scan / gitleaks` (full history) and `leak-scan / denylist` (tree and all messages) |

Besides the private denylist, `scripts/leak-check.sh` flags GUIDs, IPv4 addresses
outside the documentation ranges, email addresses outside `example.com`, 12-digit
numbers, internal hostnames and private keys.

## When something is flagged

Replace it with a placeholder (`<org>`, `<tenant-id>`, `example.com`,
`192.0.2.10`). If the text is genuinely public, such as a Microsoft-published
application ID, add an exact pattern for it to `.leak-allow` in the same change,
with a comment saying why.

Don't bypass the hooks with `--no-verify`. If something does get pushed, tell the
platform team straight away: deleting the branch doesn't unpublish it, and any
credential involved must be rotated.
