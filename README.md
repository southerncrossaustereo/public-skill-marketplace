# Public skill marketplace

Claude skills for everyday work, from Seven Media Group. The repository is
public so anyone can install them without a GitHub account or sign-in.

There are no plugins yet.

## Install (Claude Code)

```bash
claude plugin marketplace add southerncrossaustereo/public-skill-marketplace
```

Then install a plugin from it with `claude plugin install <plugin>@public-skill-marketplace`.

## Contributing

Everything here is published to the world. Skills must not contain internal
hostnames, IDs, ticket keys, system names or anything else that identifies how
the organisation works inside. Set up the leak-check hooks before your first
commit; see [CONTRIBUTING.md](CONTRIBUTING.md).

Each skill is `<plugin>/skills/<skill-name>/SKILL.md`. Keep skills:

- **Generic.** Use placeholders such as `<your-site>` for anything specific.
- **Small.** One task per skill, with a `description` that says when to use it.
- **Plain.** Written for people who don't work in IT.
