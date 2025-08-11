#!/usr/bin/env bash
set -euo pipefail
mkdir -p /workspace/logs
if command -v cppcheck >/dev/null 2>&1; then
  cppcheck --enable=all --inconclusive --std=c99 --language=c --error-exitcode=1 . 2> /workspace/logs/cppcheck.txt || true
  echo 'Static analysis results: /workspace/logs/cppcheck.txt'
else
  echo 'cppcheck not installed; skipping static analysis'
fi