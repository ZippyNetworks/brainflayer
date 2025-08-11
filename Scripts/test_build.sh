#!/usr/bin/env bash
set -euo pipefail
mkdir -p /workspace/logs
if ! command -v make >/dev/null 2>&1; then echo 'make not found'; exit 1; fi
make -j"${NPROC:-$(nproc || echo 2)}" 2>&1 | tee /workspace/logs/build_foreground.log | cat