#!/usr/bin/env bash
# Open a bash shell inside an existing sandbox.
# Usage: sbx_run_bash.sh SANDBOX_NAME
set -euo pipefail

name="${1:?usage: $0 SANDBOX_NAME}"

sbx exec -it "$name" bash
