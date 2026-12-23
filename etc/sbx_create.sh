#!/usr/bin/env bash
# (Re)create a sandbox from this kit and start Claude Code.
# Usage: sbx_create.sh SANDBOX_NAME
# Run it from the project directory, wherever that is: the current directory is
# mounted in the sandbox, and the kit is the repository this script lives in.
# An existing sandbox with that name is removed (sbx asks to confirm): its conversations
# and caches are lost, the project directory is kept.
set -euo pipefail

name="${1:?usage: $0 SANDBOX_NAME}"
kit="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"

if sbx ls -q | grep -qxF -- "$name"; then
  sbx rm "$name"
fi
sbx run --name "$name" "$kit" .
