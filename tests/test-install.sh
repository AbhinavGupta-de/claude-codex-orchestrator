#!/usr/bin/env bash
set -euo pipefail

repo_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

test_home="$tmp/home"
fake_bin="$tmp/bin"
capture="$tmp/cmux-args"
mkdir -p "$test_home" "$fake_bin"

cat > "$fake_bin/cmux" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$@" > "${CAPTURE:?}"
EOF
cat > "$fake_bin/codex" <<'EOF'
#!/usr/bin/env bash
if [[ -n "${CAPTURE_CODEX:-}" ]]; then
  printf '%s\n' "$@" > "$CAPTURE_CODEX"
fi
exit "${FAKE_CODEX_EXIT:-0}"
EOF
cat > "$fake_bin/claude" <<'EOF'
#!/usr/bin/env bash
exit 0
EOF
chmod 700 "$fake_bin/cmux" "$fake_bin/codex" "$fake_bin/claude"

HOME="$test_home" PATH="$fake_bin:$PATH" bash "$repo_dir/install.sh" >/dev/null

cmp "$repo_dir/bin/codex-run" "$test_home/.local/bin/codex-run"
cmp "$repo_dir/system-prompt.md" \
  "$test_home/.claude/codex-orchestrator/system-prompt.md"

printf '%s\n' 'local prompt customization' \
  > "$test_home/.claude/codex-orchestrator/system-prompt.md"
HOME="$test_home" PATH="$fake_bin:$PATH" bash "$repo_dir/install.sh" >/dev/null 2>&1
cmp "$repo_dir/system-prompt.md" \
  "$test_home/.claude/codex-orchestrator/system-prompt.md"
backup_files=("$test_home"/.claude/codex-orchestrator/system-prompt.md.bak.*)
[[ ${#backup_files[@]} -eq 1 ]]
grep -q 'local prompt customization' "${backup_files[0]}"

CAPTURE="$capture" HOME="$test_home" PATH="$fake_bin:$test_home/.local/bin:$PATH" \
  "$test_home/.local/bin/claude-codex-orchestrator"
if grep -q 'dangerously-skip-permissions' "$capture"; then
  printf '%s\n' 'safe launcher unexpectedly bypassed permissions' >&2
  exit 1
fi

CAPTURE="$capture" HOME="$test_home" PATH="$fake_bin:$test_home/.local/bin:$PATH" \
  CLAUDE_ORCHESTRATOR_UNSAFE=1 \
  "$test_home/.local/bin/claude-codex-orchestrator" 2>/dev/null
grep -q 'dangerously-skip-permissions' "$capture"

workspace="$tmp/workspace"
mkdir -p "$workspace"

codex_capture="$tmp/codex-args"
HOME="$test_home" PATH="$fake_bin:$test_home/.local/bin:$PATH" \
  CAPTURE_CODEX="$codex_capture" \
  "$test_home/.local/bin/codex-worker" builder \
    --headless --cwd "$workspace" --name safe -- "test task" >/dev/null
for _attempt in $(seq 1 100); do
  [[ -f "$codex_capture" ]] && break
  sleep 0.01
done
grep -q 'workspace-write' "$codex_capture"
if grep -q 'dangerously-bypass-approvals-and-sandbox' "$codex_capture"; then
  printf '%s\n' 'safe worker unexpectedly bypassed sandboxing' >&2
  exit 1
fi

unsafe_capture="$tmp/codex-unsafe-args"
HOME="$test_home" PATH="$fake_bin:$test_home/.local/bin:$PATH" \
  CAPTURE_CODEX="$unsafe_capture" CODEX_WORKER_UNSAFE=1 \
  "$test_home/.local/bin/codex-worker" builder \
    --headless --cwd "$workspace" --name unsafe -- "test task" >/dev/null 2>&1
for _attempt in $(seq 1 100); do
  [[ -f "$unsafe_capture" ]] && break
  sleep 0.01
done
grep -q 'dangerously-bypass-approvals-and-sandbox' "$unsafe_capture"

failure_capture="$tmp/codex-failure-args"
failure_output="$(
  HOME="$test_home" PATH="$fake_bin:$test_home/.local/bin:$PATH" \
    CAPTURE_CODEX="$failure_capture" FAKE_CODEX_EXIT=7 \
    "$test_home/.local/bin/codex-worker" builder \
      --headless --cwd "$workspace" --name failure -- "test task"
)"
failure_run="$(
  printf '%s\n' "$failure_output" | sed -n 's/^run_dir=//p' | head -1
)"
for _attempt in $(seq 1 100); do
  [[ -f "$failure_run/status" ]] &&
    grep -qE '^[0-9]+$' "$failure_run/status" &&
    break
  sleep 0.01
done
[[ "$(cat "$failure_run/status")" == "7" ]]

traversal_output="$(
  HOME="$test_home" PATH="$fake_bin:$test_home/.local/bin:$PATH" \
    "$test_home/.local/bin/codex-worker" builder \
      --headless --cwd "$workspace" --name "../../outside" -- "test task"
)"
traversal_run="$(
  printf '%s\n' "$traversal_output" | sed -n 's/^run_dir=//p' | head -1
)"
[[ "$traversal_run" == "$test_home/.claude/codex-orchestrator/logs/"* ]]
[[ "$traversal_run" != *"/../"* ]]

duplicate_output="$(
  HOME="$test_home" PATH="$fake_bin:$test_home/.local/bin:$PATH" \
    "$test_home/.local/bin/codex-worker" builder \
      --headless --cwd "$workspace" --name "../../outside" -- "test task"
)"
duplicate_run="$(
  printf '%s\n' "$duplicate_output" | sed -n 's/^run_dir=//p' | head -1
)"
[[ "$traversal_run" != "$duplicate_run" ]]

printf '%s\n' 'install tests passed'
