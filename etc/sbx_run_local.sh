#!/usr/bin/env bash
# Reattach to an existing sandbox using a local LLM server on the host, port 8000.
# All model tiers map to the same local model; the token is a dummy.
# API_TIMEOUT_MS allows for slow generation (50 min). LSP tool is disabled.
# Usage: sbx_run_local.sh SANDBOX_NAME
set -euo pipefail

name="${1:?usage: $0 SANDBOX_NAME}"

sbx run --name "$name" -e ANTHROPIC_BASE_URL='http://host.docker.internal:8000' -e ANTHROPIC_AUTH_TOKEN='6666' -e ANTHROPIC_DEFAULT_OPUS_MODEL='Qwen4-35B-A3B-oQ8e-mtp' -e ANTHROPIC_DEFAULT_SONNET_MODEL='Qwen4-35B-A3B-oQ8e-mtp' -e ANTHROPIC_DEFAULT_HAIKU_MODEL='Qwen4-35B-A3B-oQ8e-mtp' -e API_TIMEOUT_MS=3000000 -e CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1 -- --disallowedTools LSP --dangerously-skip-permissions
