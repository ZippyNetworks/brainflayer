#!/usr/bin/env bash
set -euo pipefail
mkdir -p /workspace/logs
if [[ ! -x ./brainflayer ]]; then echo 'brainflayer binary missing'; exit 1; fi
./hex2blf example.hex example.blf >/workspace/logs/hex2blf.log 2>&1 || true
./blfchk -b example.blf < example.hex | head -n 5 | tee /workspace/logs/blfchk_sample.txt | cat
./brainflayer -h | head -n 40 | tee /workspace/logs/brainflayer_help.txt | cat
./brainflayer -v -b example.blf -i README.md | head -n 10 | tee /workspace/logs/brainflayer_basic.txt | cat
./brainflayer -v -I 0000000000000000000000000000000000000000000000000000000000000001 -b example.blf | head -n 3 | tee /workspace/logs/brainflayer_incremental.txt | cat