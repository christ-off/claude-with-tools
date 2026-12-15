#!/usr/bin/env bash
# Reattach to an existing sandbox using the Anthropic API (not 'sbx --cloud').
# Arguments after '--' go to Claude Code; "Hi !" is the first prompt.
# Usage: sbx_run_cloud.sh SANDBOX_NAME
set -euo pipefail

name="${1:?usage: $0 SANDBOX_NAME}"

sbx run --name "$name" -- "Hi !" --dangerously-skip-permissions
