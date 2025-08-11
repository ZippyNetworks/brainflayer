#!/usr/bin/env bash
set -euo pipefail
start_ts=$(date +%s)
/workspace/Scripts/test_build.sh || true
if [[ -x ./brainflayer ]]; then
  /workspace/Scripts/test_static_analysis.sh || true
  /workspace/Scripts/test_functional.sh || true
fi
end_ts=$(date +%s)
echo "Test run seconds: $((end_ts-start_ts))" | tee -a /workspace/logs/test_times.txt