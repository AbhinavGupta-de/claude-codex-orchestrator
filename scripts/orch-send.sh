#!/usr/bin/env bash
set -euo pipefail
# orch-send.sh -- send text to a cmux worker surface
# Usage: orch-send.sh "<workspace_ref> <surface_ref>" "text to send"
# Note: use \n in text to send Enter, \t to send Tab (cmux escape sequences)

target_ref="${1:?orch-send: target_ref required}"
text="${2:?orch-send: text required}"

workspace="$(printf '%s' "$target_ref" | awk '{print $1}')"
surface="$(printf '%s' "$target_ref" | awk '{print $2}')"

cmux send --workspace "$workspace" --surface "$surface" "$text"
