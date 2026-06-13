# claude-codex-orchestrator

Launch Claude Code as a **Codex-first orchestrator** inside [cmux](https://cmux.app). Claude decides and decomposes; Codex workers (and optionally Claude subagents) do the actual work in visible cmux tabs.

## What this is

A thin shell layer that:

1. Wraps `cmux claude-teams` with a system prompt that locks Claude into an orchestrator role
2. Provides `codex-worker` — a launcher that opens a named Codex tab in the current cmux workspace, delivers the task safely via file, and prints back `await_command / read_command / close_command`
3. Includes helper scripts (`orch-spawn`, `orch-await`, `orch-send`) for managing cmux surfaces

The result: type `cw`, give Claude a task, and it spawns visible `cw:<role>:<slug>` Codex tabs for each piece of work rather than doing everything in one context.

## The hybrid model

Workers come in two kinds — you tell Claude which to use at kickoff:

| Runner | Spawned via | Best for |
|--------|-------------|----------|
| **Codex worker** | `codex-worker` | Code edits, refactors, diff-heavy review |
| **Claude agent** | Claude's `Agent` tool | Research, architecture, testing, reasoning |

The five roles (`researcher`, `architect`, `worker`, `tester`, `reviewer`) can each be assigned to either runner. The orchestrator asks you at the start of every run.

**Standard flow:** `worker` → `tester` → `reviewer`  
**Brainstorm flow:** `researcher + architect` (parallel) → approval gate → `worker` → `tester` → `reviewer`

## Prerequisites

- [cmux](https://cmux.app) — the terminal multiplexer this is built around
- [Codex CLI](https://github.com/openai/codex) — `codex` on your PATH
- [Claude Code](https://claude.ai/code) — `claude` on your PATH

## Install

```bash
git clone https://github.com/AbhinavGupta-de/claude-codex-orchestrator
cd claude-codex-orchestrator
bash install.sh
```

Then add to your shell rc:

```bash
alias cw='claude-codex-orchestrator'
alias cx='cmux codex-teams --profile cx --search --dangerously-bypass-approvals-and-sandbox'
export PATH="$PATH:$HOME/.local/bin"  # if not already set
```

## Usage

```bash
# Start orchestrator session (from inside a cmux session)
cw

# Spawn a Codex worker directly (also works from the orchestrator)
codex-worker worker --cwd "$PWD" --name "auth-refactor" -- "Refactor the auth middleware to use JWTs."

# Spawn with a multiline prompt file
codex-worker researcher --cwd "$PWD" --name "db-options" --prompt-file ./prompts/db-research.md

# Close a finished worker tab
codex-worker --close "workspace:1 surface:5"
```

Each `codex-worker` call prints:

```
run_dir=/path/to/log
target_ref=workspace:1 surface:5
mode=tab
await_command=...   # poll until done
read_command=...    # read screen output
close_command=...   # close the tab when finished
```

## Custom Claude launcher

If you use a custom Claude hook (e.g. a wrapper that adds hooks or logging), set `CMUX_CUSTOM_CLAUDE_PATH` before running `cw`:

```bash
export CMUX_CUSTOM_CLAUDE_PATH="$HOME/.local/bin/my-claude-hook"
cw
```

## Headless mode

If run outside cmux, `codex-worker` falls back to headless mode (runs `codex exec` in the background):

```bash
codex-worker worker --headless --cwd "$PWD" --name "fix" -- "Fix the failing test in auth_test.go"
```

## Tracking

Each run creates `.codex-orchestration/track.md` in the target workspace with the task, plan, worker table, and evidence. This file is workspace-local and not committed unless you explicitly choose to.

## Optional: learning capture

Pairs well with [cmux-codex-orchestration](https://github.com/notpritam/cmux-codex-orchestration) for per-run learning capture, improvement tracking, and the full `start-flow.sh` multi-worker launcher.

## File layout

```
bin/
  claude-codex-orchestrator   # cw launcher
  codex-worker                # Codex tab spawner
scripts/
  orch-spawn.sh               # open a new cmux surface
  orch-await.sh               # poll surface for completion
  orch-send.sh                # send text to a surface
system-prompt.md              # injected into every cw session
install.sh                    # copies files to ~/.local/bin etc.
```

Installed to:

```
~/.local/bin/claude-codex-orchestrator
~/.local/bin/codex-worker
~/.claude/skills/orchestrator/scripts/orch-{spawn,await,send}.sh
~/.claude/codex-orchestrator/system-prompt.md
```
