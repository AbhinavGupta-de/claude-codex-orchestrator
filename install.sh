#!/usr/bin/env bash
set -euo pipefail

# install.sh -- set up claude-codex-orchestrator on your machine
# Prerequisites: cmux app, Codex CLI (codex), Claude Code (claude)

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

ok()   { printf '✓  %s\n' "$*"; }
info() { printf '   %s\n' "$*"; }
warn() { printf '⚠  %s\n' "$*"; }

printf '\n=== claude-codex-orchestrator install ===\n\n'

# Check prerequisites
missing=0
for cmd in cmux codex claude; do
  if command -v "$cmd" >/dev/null 2>&1; then
    ok "$cmd found"
  else
    warn "$cmd not found — install it before using this tool"
    missing=$((missing + 1))
  fi
done
[[ "$missing" -gt 0 ]] && printf '\nInstall missing prerequisites, then re-run.\n\n'

# 1. Binaries → ~/.local/bin/
mkdir -p "$HOME/.local/bin"
install -m 700 "$REPO_DIR/bin/claude-codex-orchestrator" "$HOME/.local/bin/"
install -m 700 "$REPO_DIR/bin/codex-run" "$HOME/.local/bin/"
install -m 700 "$REPO_DIR/bin/codex-worker" "$HOME/.local/bin/"
ok "binaries → ~/.local/bin/"

# 2. Orchestrator scripts → ~/.claude/skills/orchestrator/scripts/
mkdir -p "$HOME/.claude/skills/orchestrator/scripts"
install -m 700 "$REPO_DIR/scripts/orch-spawn.sh" \
  "$HOME/.claude/skills/orchestrator/scripts/"
install -m 700 "$REPO_DIR/scripts/orch-await.sh" \
  "$HOME/.claude/skills/orchestrator/scripts/"
install -m 700 "$REPO_DIR/scripts/orch-send.sh" \
  "$HOME/.claude/skills/orchestrator/scripts/"
ok "orch scripts → ~/.claude/skills/orchestrator/scripts/"

# 3. System prompt → ~/.claude/codex-orchestrator/system-prompt.md
mkdir -p "$HOME/.claude/codex-orchestrator/logs"
if [[ -f "$HOME/.claude/codex-orchestrator/system-prompt.md" ]] &&
   ! cmp -s "$REPO_DIR/system-prompt.md" \
     "$HOME/.claude/codex-orchestrator/system-prompt.md"; then
  prompt_backup="$HOME/.claude/codex-orchestrator/system-prompt.md.bak.$(date +%Y%m%d-%H%M%S)-$$"
  cp -p "$HOME/.claude/codex-orchestrator/system-prompt.md" "$prompt_backup"
  chmod 600 "$prompt_backup"
  warn "existing system prompt backed up to $prompt_backup"
fi
install -m 600 "$REPO_DIR/system-prompt.md" "$HOME/.claude/codex-orchestrator/system-prompt.md"
ok "system-prompt.md → ~/.claude/codex-orchestrator/"

# 4. Aliases
printf '\n--- Add these aliases to your shell rc file ---\n\n'
printf 'alias cw=%q\n' 'claude-codex-orchestrator'
printf 'alias cx=%q\n' 'cmux codex-teams --profile cx --search'
printf '\n'
info "~/.local/bin must be on your PATH (add: export PATH=\"\$PATH:\$HOME/.local/bin\")"

printf '\n=== Done ===\n'
printf 'Run `cw` from inside a cmux session to start the orchestrator.\n\n'
