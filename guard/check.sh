#!/usr/bin/env bash
# GUARD DOG: four read-only security checks. Run by guard.sh every GUARD_INTERVAL seconds.
# Events go to data/security.log. Real security events also write the time into
# data/security_event.flag, which makes the pet SCARED.
# No "set -e": grep returns 1 when it finds nothing, and that is normal here.
set -u
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$ROOT/config/settings.sh"
mkdir -p "$DATA_DIR"
EVENTS="$DATA_DIR/security.log"
FLAG="$DATA_DIR/security_event.flag"
PORTS_FILE="$DATA_DIR/known_ports.txt"
WATCHED="$DATA_DIR/watch_me.txt"
HASH_FILE="$DATA_DIR/watch_me.sha256"
touch "$EVENTS"

log_event() {            # usage: log_event TYPE "details"   (makes the pet scared)
  printf '%s | %s | %s\n' "$(date --iso-8601=seconds)" "$1" "$2" >> "$EVENTS"
  date +%s > "$FLAG"
}

# ---- Check 1: NEW listening ports. The first run only records what is normal. ----
current="$(ss -H -tuln 2>/dev/null | awk '{print $1" "$5}' | sort -u)"
if [[ ! -f "$PORTS_FILE" ]]; then
  printf '%s\n' "$current" > "$PORTS_FILE"
else
  while IFS= read -r p; do
    [[ -n "$p" ]] || continue
    if ! grep -Fxq "$p" "$PORTS_FILE"; then log_event NEW_LISTENING_PORT "$p"; fi
  done <<< "$current"
  printf '%s\n' "$current" > "$PORTS_FILE"      # a new port is reported once, then it is "known"
fi

# ---- Check 2: failed logins in the last GUARD_INTERVAL seconds (needs permission to read the journal) ----
if command -v journalctl >/dev/null 2>&1; then
  failed="$(journalctl --since "${GUARD_INTERVAL} seconds ago" --no-pager -q 2>/dev/null \
            | grep -Ei 'failed password|authentication failure|invalid user' | tail -n 3)"
  if [[ -n "$failed" ]]; then
    log_event FAILED_LOGIN "$(echo "$failed" | tr '\n' ';' | cut -c1-300)"
  fi
fi

# ---- Check 3: unknown process using a lot of CPU. Information only (does NOT scare the pet),
# ---- otherwise every CPU stress test would also show Scared. ps %CPU is an average since the process started.
high="$(ps -eo pcpu=,comm= --sort=-pcpu | awk -v lim="$CPU_PROC_WARN" '$1+0 >= lim {print $1"% "$2}' \
        | grep -Ev " (${KNOWN_PROCS})$" | head -n 3)"
if [[ -n "$high" ]]; then
  printf '%s | HIGH_CPU_PROCESS | %s\n' "$(date --iso-8601=seconds)" "$(echo "$high" | tr '\n' ';')" >> "$EVENTS"
fi

# ---- Check 4: file integrity with sha256sum. Watches data/watch_me.txt only. ----
[[ -f "$WATCHED" ]] || echo "SysPet watched file. Do not edit." > "$WATCHED"
if [[ ! -f "$HASH_FILE" ]]; then
  (cd "$DATA_DIR" && sha256sum watch_me.txt > watch_me.sha256)
elif ! (cd "$DATA_DIR" && sha256sum -c watch_me.sha256 --status 2>/dev/null); then
  log_event FILE_CHANGED "data/watch_me.txt no longer matches its sha256 checksum"
  (cd "$DATA_DIR" && sha256sum watch_me.txt > watch_me.sha256)   # accept the new version, so we report once
fi