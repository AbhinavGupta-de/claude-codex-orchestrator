# Security

Do not include credentials, private source, customer data, raw prompts, event
streams, session identifiers, terminal logs, or machine-specific paths in a
public issue or pull request.

For a sensitive report, contact the repository owner through a private channel
you already trust. If no private channel is available, publish only a sanitized
description of the impact and hold back secrets and exploit details.

Before sharing diagnostic output, redact:

- API keys, tokens, cookies, and credentials;
- private repository, branch, customer, and environment names;
- user names, email addresses, local paths, and machine identifiers; and
- raw prompt, source, command, tool-output, and event-stream content.

`codex-run` stores raw runs outside repositories with owner-only permissions.
Do not weaken that boundary or publish a run directory.
