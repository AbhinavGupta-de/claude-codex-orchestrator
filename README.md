# claude-codex-orchestrator

Run Claude Code as a Codex-first orchestrator inside
[cmux](https://cmux.app). Claude handles decomposition, research, and
synthesis; Codex handles implementation through a resumable non-interactive
runner.

## Components

- `claude-codex-orchestrator`: launches `cmux claude-teams` with the
  orchestration prompt.
- `codex-run`: default worker transport using `codex exec --json` and
  `codex exec resume`.
- `codex-worker`: legacy visible-tab transport for interactive sessions.
- `scripts/orch-*.sh`: helpers used only by the legacy tab flow.

`codex-run` is the default because process exit is a reliable completion signal
and its Codex thread ID can be resumed. The visible-tab flow detects completion
from terminal output and remains available only when a user wants to watch the
Codex TUI.

## Prerequisites

- [cmux](https://cmux.app)
- [Codex CLI](https://github.com/openai/codex) on `PATH`
- [Claude Code](https://claude.ai/code) on `PATH`

## Install

```bash
git clone https://github.com/AbhinavGupta-de/claude-codex-orchestrator
cd claude-codex-orchestrator
bash install.sh
```

Add `~/.local/bin` to `PATH`, then optionally add:

```bash
alias cw='claude-codex-orchestrator'
alias cx='cmux codex-teams --profile cx --search'
```

The installer updates the versioned system prompt on each run so the installed
workflow does not silently drift behind the repository. A differing installed
prompt is backed up before replacement.

## Default usage

Start Claude as the orchestrator:

```bash
cw
```

Run Codex directly:

```bash
codex-run start -C "$PWD" "Fix the failing test in auth_test.go"
codex-run start -C "$PWD" - < prompt.md
codex-run read <run_dir>
codex-run resume <run_dir-or-thread-id> "Address the review findings"
```

Invoke `start` and `resume` as background jobs when your host can notify the
orchestrator on process exit. Run-directory resume restores the original
workspace; bare thread-ID resume requires an explicit `-C <cwd>`.

`codex-run read` prints final messages only. Raw events can contain sensitive
tool output and are available only through the explicit debugging form:

```bash
codex-run read --events <run_dir>
```

## Private run data

Prompts and event streams can contain source code, commands, tool output,
credentials, or customer context. `codex-run` therefore:

- stores runs outside repositories under
  `${XDG_STATE_HOME:-$HOME/.local/state}/codex-run/runs`;
- creates run directories and files for the current user only; and
- never writes its raw event stream into the target repository.

Set `CODEX_RUNS_DIR` only when you deliberately want another private location.
Do not commit run directories or publish session identifiers.

Codex requires a Git repository by default. Use `--allow-non-repo` only after
deliberately choosing a non-repository workspace.

## Sandboxing

`codex-run` defaults to `workspace-write`. Use `-s read-only` for review work:

```bash
codex-run start -C "$PWD" -s read-only "Review the current diff"
```

The launchers do not bypass permission checks by default. Two explicit,
high-risk compatibility switches remain for trusted, externally sandboxed
environments:

```bash
CLAUDE_ORCHESTRATOR_UNSAFE=1 cw
CODEX_WORKER_UNSAFE=1 codex-worker ...
```

These switches disable normal safety boundaries. Do not use them on untrusted
repositories or for production operations.

## Legacy visible-tab mode

Use `codex-worker` only when a visible Codex TUI is specifically useful:

```bash
codex-worker builder --cwd "$PWD" --name "auth-refactor" -- \
  "Refactor the auth middleware"
```

The command prints the run directory, cmux target, read command, and close
command. Its screen-based completion detection is heuristic; prefer
`codex-run` for substantive work.

## Custom Claude launcher

Set `CMUX_CUSTOM_CLAUDE_PATH` before running `cw`:

```bash
export CMUX_CUSTOM_CLAUDE_PATH="$HOME/.local/bin/my-claude-hook"
cw
```

## Development

```bash
bash -n bin/* install.sh scripts/*.sh tests/*.sh
tests/test-codex-run.sh
tests/test-install.sh
```

See [docs/codex-run-design.md](docs/codex-run-design.md) for the transport
design, data-handling rules, and compatibility notes.

## Installed files

```text
~/.local/bin/claude-codex-orchestrator
~/.local/bin/codex-run
~/.local/bin/codex-worker
~/.claude/skills/orchestrator/scripts/orch-{spawn,await,send}.sh
~/.claude/codex-orchestrator/system-prompt.md
```

## License

No open-source license has been selected yet. The source is visible for review,
but redistribution and derivative use are not granted until the repository
owner adds a license.
