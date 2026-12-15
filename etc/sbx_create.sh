#!/usr/bin/env bash
# (Re)create a sandbox from this kit and start Claude Code.
# Usage: sbx_create.sh SANDBOX_NAME
# Run from a project directory that sits next to claude-with-tools/:
# ../claude-with-tools is the kit, '.' is the project mounted in the sandbox.
# An existing sandbox with that name is removed (sbx asks to confirm): its conversations
# and caches are lost, the project directory is kept.
set -euo pipefail

name="${1:?usage: $0 SANDBOX_NAME}"

if sbx ls -q | grep -qxF -- "$name"; then
  sbx rm "$name"
fi
sbx run --name "$name" ../claude-with-tools .
