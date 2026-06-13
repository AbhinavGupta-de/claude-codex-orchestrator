#!/usr/bin/env bash
set -euo pipefail
# orch-spawn.sh -- create a new terminal surface in current cmux workspace
# Usage: orch-spawn.sh [workspace_ref_or_uuid]
# Outputs: "<workspace_ref> <surface_ref>" on stdout

ws_arg="${1:-${CMUX_WORKSPACE_ID:-}}"

if [[ -n "$ws_arg" ]]; then
  out="$(cmux new-surface --type terminal --workspace "$ws_arg" 2>&1)"
else
  out="$(cmux new-surface --type terminal 2>&1)"
fi

# Output format: "OK surface:N pane:N workspace:N"
surface="$(printf '%s' "$out" | awk '{print $2}')"
ws_ref="$(printf '%s' "$out" | awk '{print $4}')"

if [[ -z "$surface" || "${surface:0:7}" != "surface" ]]; then
  printf 'orch-spawn: failed to create surface: %s\n' "$out" >&2
  exit 1
fi

printf '%s %s\n' "$ws_ref" "$surface"
