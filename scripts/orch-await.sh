#!/usr/bin/env bash
set -euo pipefail
# orch-await.sh -- poll a worker surface until completion is detected or timeout
# Usage: orch-await.sh "<workspace_ref> <surface_ref>" [timeout_secs=900] [poll_interval=5]
# Exits 0 on completion detected, 1 on timeout

target_ref="${1:?orch-await: target_ref required (e.g. \"workspace:1 surface:5\")}"
timeout_secs="${2:-900}"
poll_interval="${3:-5}"

workspace="$(printf '%s' "$target_ref" | awk '{print $1}')"
surface="$(printf '%s' "$target_ref" | awk '{print $2}')"

elapsed=0
while [[ "$elapsed" -lt "$timeout_secs" ]]; do
  screen="$(cmux read-screen --workspace "$workspace" --surface "$surface" --scrollback --lines 50 2>/dev/null || true)"

  # Heuristic: Codex completion signals in screen text
  if printf '%s' "$screen" | grep -qE '(Task complete|No changes needed|All done|I have (completed|finished)|Done\.|Finished\.)' 2>/dev/null; then
    printf 'orch-await: completion detected at %ds\n' "$elapsed" >&2
    exit 0
  fi

  sleep "$poll_interval"
  elapsed=$((elapsed + poll_interval))
done

printf 'orch-await: timeout after %ds — inspect manually with read_command\n' "$timeout_secs" >&2
exit 1
