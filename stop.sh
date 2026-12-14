#!/usr/bin/env bash
# Stop everything, however it was started (short patterns on purpose).
pkill -f "collector.sh"; pkill -f "brain.sh"; pkill -f "guard.sh"; pkill -f "server.py"
sleep 1
if pgrep -f "collector.sh|brain.sh|guard.sh|server.py" >/dev/null; then echo "Something is still running:"; pgrep -af "collector.sh|brain.sh|guard.sh|server.py"
else echo "SysPet stopped."; fi
