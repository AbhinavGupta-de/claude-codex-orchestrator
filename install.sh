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
cp "$REPO_DIR/bin/claude-codex-orchestrator" "$HOME/.local/bin/"
cp "$REPO_DIR/bin/codex-worker" "$HOME/.local/bin/"
chmod +x "$HOME/.local/bin/claude-codex-orchestrator" "$HOME/.local/bin/codex-worker"
ok "binaries → ~/.local/bin/"

# 2. Orchestrator scripts → ~/.claude/skills/orchestrator/scripts/
mkdir -p "$HOME/.claude/skills/orchestrator/scripts"
cp "$REPO_DIR/scripts/orch-spawn.sh" "$HOME/.claude/skills/orchestrator/scripts/"
cp "$REPO_DIR/scripts/orch-await.sh" "$HOME/.claude/skills/orchestrator/scripts/"
cp "$REPO_DIR/scripts/orch-send.sh"  "$HOME/.claude/skills/orchestrator/scripts/"
chmod +x "$HOME/.claude/skills/orchestrator/scripts/"*.sh
ok "orch scripts → ~/.claude/skills/orchestrator/scripts/"

# 3. System prompt → ~/.claude/codex-orchestrator/system-prompt.md
mkdir -p "$HOME/.claude/codex-orchestrator/logs"
if [[ -f "$HOME/.claude/codex-orchestrator/system-prompt.md" ]]; then
  warn "system-prompt.md already exists — skipping (delete it first to overwrite)"
else
  cp "$REPO_DIR/system-prompt.md" "$HOME/.claude/codex-orchestrator/system-prompt.md"
  ok "system-prompt.md → ~/.claude/codex-orchestrator/"
fi

# 4. Aliases
printf '\n--- Add these aliases to your shell rc file ---\n\n'
printf 'alias cw=%q\n' 'claude-codex-orchestrator'
printf 'alias cx=%q\n' 'cmux codex-teams --profile cx --search --dangerously-bypass-approvals-and-sandbox'
printf '\n'
info "~/.local/bin must be on your PATH (add: export PATH=\"\$PATH:\$HOME/.local/bin\")"

printf '\n=== Done ===\n'
printf 'Run `cw` from inside a cmux session to start the orchestrator.\n\n'
