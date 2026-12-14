#!/usr/bin/env bash
ALERTS="$HOME/syspet/data/alerts.log"
while true; do
  ts=$(date +"%Y-%m-%d %H:%M:%S")
  # Check 1: File integrity
  if ! sha256sum -c "$HOME/syspet/data/watch_me.sha256" --status 2>/dev/null; then
    echo "$ts | GUARD ALERT: watch_me.txt was modified!" >> "$ALERTS"
  fi
  # Check 2: New listening ports
  if ! diff -q "$HOME/syspet/data/ports_baseline.txt" <(ss -tuln) >/dev/null 2>&1; then
    echo "$ts | GUARD ALERT: Listening ports changed!" >> "$ALERTS"
  fi
  sleep 15
done
