#!/usr/bin/env bash
set -euo pipefail
# install.sh (Linux) -- set up claude-codex-orchestrator.
# Prerequisites: tmux, Codex CLI (codex), Claude Code (claude).

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ok()   { printf '✓  %s\n' "$*"; }
info() { printf '   %s\n' "$*"; }
warn() { printf '⚠  %s\n' "$*"; }

printf '\n=== claude-codex-orchestrator install (Linux) ===\n\n'

missing=0
for cmd in tmux codex claude; do
  if command -v "$cmd" >/dev/null 2>&1; then ok "$cmd found"
  else warn "$cmd not found — install it before using this tool"; missing=$((missing + 1)); fi
done
[[ "$missing" -gt 0 ]] && printf '\nInstall missing prerequisites (e.g. sudo apt install tmux), then re-run.\n'

mkdir -p "$HOME/.local/bin"
cp "$REPO_DIR/bin/claude-codex-orchestrator" "$HOME/.local/bin/"
cp "$REPO_DIR/bin/codex-worker" "$HOME/.local/bin/"
chmod +x "$HOME/.local/bin/claude-codex-orchestrator" "$HOME/.local/bin/codex-worker"
ok "binaries → ~/.local/bin/"

mkdir -p "$HOME/.claude/codex-orchestrator/logs"
if [[ -f "$HOME/.claude/codex-orchestrator/system-prompt.md" ]]; then
  warn "system-prompt.md already exists — skipping (delete it first to overwrite)"
else
  cp "$REPO_DIR/system-prompt.md" "$HOME/.claude/codex-orchestrator/system-prompt.md"
  ok "system-prompt.md → ~/.claude/codex-orchestrator/"
fi

printf '\n--- Add to your shell rc ---\n\n'
printf 'alias cw=%q\n' 'claude-codex-orchestrator'
printf 'export PATH="$PATH:$HOME/.local/bin"   # if not already on PATH\n'
printf '\n=== Done ===\n'
printf 'Start a tmux session then run `cw`:  tmux new -s soundly  &&  cw\n\n'
