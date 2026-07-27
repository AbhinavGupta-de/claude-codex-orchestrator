#!/usr/bin/env bash
set -euo pipefail

repo_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
runner="$repo_dir/bin/codex-run"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

fake_codex="$tmp/fake-codex"
workspace="$tmp/workspace"
state_home="$tmp/state with spaces"
mkdir -p "$workspace" "$state_home"
git -C "$workspace" init -q
workspace="$(cd "$workspace" && pwd -P)"

cat > "$fake_codex" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail

[[ "${1:-}" == "exec" ]] || exit 64
shift

thread_id="thread-test-123"
if [[ "${1:-}" == "resume" ]]; then
  shift
  thread_id="${1:?missing thread id}"
  shift
fi

output_file=""
prompt=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --json|--skip-git-repo-check)
      shift
      ;;
    -C|-s|-c|-o)
      if [[ "$1" == "-o" ]]; then
        output_file="${2:?missing output file}"
      fi
      shift 2
      ;;
    *)
      prompt="$1"
      shift
      ;;
  esac
done

if [[ "$prompt" == "-" ]]; then
  prompt="$(cat)"
fi

printf 'fake response: %s cwd=%s\n' "$prompt" "$PWD" > "$output_file"
printf '{"type":"thread.started","thread_id":"%s"}\n' "$thread_id"
printf '{"type":"turn.completed"}\n'
exit "${FAKE_CODEX_EXIT:-0}"
EOF
chmod 700 "$fake_codex"

mode_of() {
  if stat -f '%Lp' "$1" >/dev/null 2>&1; then
    stat -f '%Lp' "$1"
  else
    stat -c '%a' "$1"
  fi
}

start_output="$(
  CODEX_BIN="$fake_codex" XDG_STATE_HOME="$state_home" \
    "$runner" start -C "$workspace" "inline task"
)"
run_dir="$(printf '%s\n' "$start_output" | sed -n 's/^RUN_DIR=//p' | head -1)"

[[ -d "$run_dir" ]]
[[ "$run_dir" == "$state_home/codex-run/runs/"* ]]
[[ "$(cat "$run_dir/task.md")" == "inline task" ]]
[[ "$(cat "$run_dir/cwd")" == "$workspace" ]]
[[ "$(cat "$run_dir/status")" == "0" ]]
[[ "$(mode_of "$run_dir")" == "700" ]]
[[ "$(mode_of "$run_dir/task.md")" == "600" ]]
printf '%s\n' "$start_output" | grep -q 'THREAD=thread-test-123'

stdin_output="$(
  printf 'stdin task' |
    CODEX_BIN="$fake_codex" XDG_STATE_HOME="$state_home" \
      "$runner" start -C "$workspace" -
)"
stdin_run="$(printf '%s\n' "$stdin_output" | sed -n 's/^RUN_DIR=//p' | head -1)"
[[ "$(cat "$stdin_run/task.md")" == "stdin task" ]]

resume_output="$(
  CODEX_BIN="$fake_codex" XDG_STATE_HOME="$state_home" \
    "$runner" resume "$run_dir" "follow-up"
)"
printf '%s\n' "$resume_output" | grep -q 'EXIT=0'
[[ "$(cat "$run_dir/task-2.md")" == "follow-up" ]]
[[ -f "$run_dir/last-2.md" ]]
grep -q "cwd=$workspace" "$run_dir/last-2.md"

read_output="$(
  CODEX_BIN="$fake_codex" XDG_STATE_HOME="$state_home" \
    "$runner" read "$run_dir"
)"
printf '%s\n' "$read_output" | grep -q 'STATUS=0 THREAD=thread-test-123'
printf '%s\n' "$read_output" | grep -q 'fake response: inline task'
printf '%s\n' "$read_output" | grep -q 'fake response: follow-up'
if printf '%s\n' "$read_output" | grep -q 'turn.completed'; then
  printf '%s\n' 'read exposed raw events without --events' >&2
  exit 1
fi

events_output="$(
  CODEX_BIN="$fake_codex" XDG_STATE_HOME="$state_home" \
    "$runner" read --events "$run_dir"
)"
printf '%s\n' "$events_output" | grep -q 'turn.completed'

if CODEX_BIN="$fake_codex" XDG_STATE_HOME="$state_home" \
  "$runner" resume thread-test-123 "missing cwd" >/dev/null 2>&1; then
  printf '%s\n' 'thread resume unexpectedly accepted a missing cwd' >&2
  exit 1
fi

non_repo="$tmp/non-repo"
mkdir -p "$non_repo"
if CODEX_BIN="$fake_codex" XDG_STATE_HOME="$state_home" \
  "$runner" start -C "$non_repo" "unsafe default" >/dev/null 2>&1; then
  printf '%s\n' 'non-repository start unexpectedly succeeded without opt-in' >&2
  exit 1
fi
CODEX_BIN="$fake_codex" XDG_STATE_HOME="$state_home" \
  "$runner" start -C "$non_repo" --allow-non-repo "explicit opt-in" >/dev/null

failure_output="$tmp/failure.out"
if CODEX_BIN="$fake_codex" XDG_STATE_HOME="$state_home" FAKE_CODEX_EXIT=7 \
  "$runner" start -C "$workspace" "expected failure" > "$failure_output"; then
  printf '%s\n' 'Codex failure unexpectedly returned success' >&2
  exit 1
else
  failure_rc=$?
fi
[[ "$failure_rc" == "7" ]]
failure_run="$(
  sed -n 's/^RUN_DIR=//p' "$failure_output" | head -1
)"
[[ "$(cat "$failure_run/status")" == "7" ]]

[[ "$("$runner" version)" == "codex-run 0.2.0" ]]

printf '%s\n' 'codex-run tests passed'
