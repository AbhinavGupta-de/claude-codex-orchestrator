# claude-codex-orchestrator (Linux / tmux)

Launch Claude Code as a **Codex-first orchestrator**. Claude decides and decomposes; Codex (gpt-5.x) workers — and optionally Claude subagents — do the actual work in visible **tmux windows**.

> Linux port of the original cmux-based tool. The multiplexer is now **tmux**, and Codex workers run **non-interactive** (`codex exec`): completion is the process exit code, not screen-scraping. Run `cw` inside a tmux session and it survives SSH drops.

## What this is

A thin shell layer that:

1. Wraps `claude` with a system prompt that locks it into an orchestrator role (the `cw` alias)
2. Provides `codex-worker` — opens a named Codex window in the current tmux session, delivers the task via file, and prints back `await_command / read_command / close_command`

Type `cw`, give Claude a task, and it spawns `cw:<role>:<slug>` Codex windows for each piece of work. `tmux attach` to watch any worker live.

## The hybrid model

| Runner | Spawned via | Best for |
|--------|-------------|----------|
| **Codex worker** | `codex-worker` | Code edits, refactors, diff-heavy review |
| **Claude agent** | Claude's `Agent` tool | Research, architecture, testing, reasoning |

Roles (`researcher`, `architect`, `worker`, `tester`, `reviewer`) can each be either runner — the orchestrator asks at kickoff.

**Standard flow:** `worker` → `tester` → `reviewer`
**Brainstorm flow:** `researcher + architect` (parallel) → approval gate → `worker` → `tester` → `reviewer`

## Prerequisites

- **tmux** — `sudo apt install tmux`
- [Codex CLI](https://github.com/openai/codex) — `codex` on your PATH, logged in (`codex login`)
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
export PATH="$PATH:$HOME/.local/bin"   # if not already set
```

## Usage

```bash
# Start a persistent session, then the orchestrator (survives SSH drops)
tmux new -s soundly
cw

# Spawn a Codex worker directly (also works from inside the orchestrator)
codex-worker worker --cwd "$PWD" --name "auth-refactor" -- "Refactor the auth middleware to use JWTs."

# Multiline prompt from a file
codex-worker researcher --cwd "$PWD" --name "db-options" --prompt-file ./prompts/db-research.md

# Close a finished worker window
codex-worker --close "window:@3"
```

Each `codex-worker` call prints:

```
run_dir=~/.claude/codex-orchestrator/logs/<ts>-<name>
target_ref=window:@3        # tmux window id (tmux mode only)
mode=tmux                   # or: headless
await_command=...           # poll <run_dir>/status until the worker exits
read_command=...            # cat the worker's final message
close_command=...           # kill the window / pid
```

## Sandbox note

Codex workers run with `--dangerously-bypass-approvals-and-sandbox` — they edit files directly. This box's bwrap sandbox can't start (AppArmor blocks unprivileged user namespaces: `RTM_NEWADDR: Operation not permitted`), so bypass is required, not optional. Only run this on a machine and repo you trust, and scope each task tightly.

## Headless mode

Outside tmux (or with `--headless`), workers run in the background instead of a window — same `task.md` / `output.log` / `last-message.md` / `status` files in the run dir:

```bash
codex-worker worker --headless --cwd "$PWD" --name "fix" -- "Fix the failing test in auth_test.go"
```

## Tracking

The orchestrator creates `.codex-orchestration/track.md` in the target repo (task, plan, worker table, evidence). Workspace-local; not committed unless you choose to.

## File layout

```
bin/
  claude-codex-orchestrator   # cw launcher (claude + orchestrator system prompt)
  codex-worker                # Codex worker spawner (tmux window or headless)
system-prompt.md              # injected into every cw session
install.sh                    # copies files to ~/.local/bin etc.
```

Installed to:

```
~/.local/bin/claude-codex-orchestrator
~/.local/bin/codex-worker
~/.claude/codex-orchestrator/system-prompt.md
~/.claude/codex-orchestrator/logs/        # per-run worker logs
```
