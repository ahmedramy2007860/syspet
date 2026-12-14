#!/usr/bin/env bash
# Start all four parts in the background. Their output goes to data/*.out
cd "$(dirname "$0")" || exit 1
mkdir -p data
nohup ./collector/collector.sh > data/collector.out 2>&1 &
nohup ./brain/brain.sh         > data/brain.out 2>&1 &
nohup ./guard/guard.sh         > data/guard.out 2>&1 &
nohup python3 server.py        > data/server.out 2>&1 &
echo "SysPet started. Open http://localhost:8080"
