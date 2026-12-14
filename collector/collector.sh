#!/usr/bin/env bash
# SENSES: measure the machine every INTERVAL seconds.
# Writes: data/history.csv (one row per sample), data/latest.json (newest sample + mood),
#         data/alerts.log (threshold alerts and recoveries).
# No "set -e" on purpose: one failed measurement must not stop the collector.
set -u
export LC_ALL=C                      # makes awk print "0.4" (dot), not "0,4"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$ROOT/config/settings.sh"
mkdir -p "$DATA_DIR"
HISTORY="$DATA_DIR/history.csv"
LATEST="$DATA_DIR/latest.json"
ALERTS="$DATA_DIR/alerts.log"
FLAG="$DATA_DIR/security_event.flag"      # written by the guard dog
PRED="$DATA_DIR/prediction.json"          # written by the brain
touch "$ALERTS"

# One header for everybody. If the file has a different header, stop with a clear message.
HEADER="timestamp,cpu_percent,memory_percent,disk_used_percent,disk_free_gb,load1,net_rx_bps,net_tx_bps,temp_c,extra_metric,mood"
if [[ ! -s "$HISTORY" ]]; then
  echo "$HEADER" > "$HISTORY"
elif [[ "$(head -n 1 "$HISTORY")" != "$HEADER" ]]; then
  echo "ERROR: $HISTORY has an old format. Run: mv $HISTORY ${HISTORY%.csv}_old.csv" >&2
  exit 1
fi

ENV_TYPE="$(systemd-detect-virt 2>/dev/null || true)"   # "kvm", "qemu"... or "none"
[[ -n "$ENV_TYPE" ]] || ENV_TYPE="unknown"
SLEEP_SAMPLES=$(( SLEEP_MINUTES * 60 / INTERVAL ))      # samples that equal SLEEP_MINUTES
prev_total=0; prev_idle=0; prev_rx=0; prev_tx=0; sleep_count=0
declare -A active_alerts=()                              # which alerts are currently ON

num()   { [[ "$1" =~ ^[0-9]+([.][0-9]+)?$ ]] && echo "$1" || echo 0; }   # validate: number or 0
over()  { awk -v x="$1" -v t="$2" 'BEGIN{exit !(x>=t)}'; }               # true if value >= threshold
under() { awk -v x="$1" -v t="$2" 'BEGIN{exit !(x<=t)}'; }               # true if value <= threshold

# CPU % = how much of the time since the last sample the CPU was NOT idle (/proc/stat).
read_cpu() {
  read -r _ user nice system idle iowait irq softirq steal _ < /proc/stat
  local total=$((user+nice+system+idle+iowait+irq+softirq+steal))
  local idle_all=$((idle+iowait))
  if (( prev_total == 0 )); then CPU=0
  else CPU=$(awk -v t="$((total-prev_total))" -v i="$((idle_all-prev_idle))" 'BEGIN{ if(t>0) printf "%.1f",100*(t-i)/t; else print 0 }')
  fi
  prev_total=$total; prev_idle=$idle_all
}

# Network counters of the default interface (bytes since boot). We turn them into bytes/second below.
read_network() {
  local iface
  iface="$(ip route 2>/dev/null | awk '/default/ {print $5; exit}')"
  [[ -n "$iface" ]] || iface="$(awk -F: 'NR>2 {gsub(/ /,"",$1); if($1!="lo"){print $1;exit}}' /proc/net/dev)"
  if [[ -n "$iface" && -r "/sys/class/net/$iface/statistics/rx_bytes" ]]; then
    RX=$(cat "/sys/class/net/$iface/statistics/rx_bytes"); TX=$(cat "/sys/class/net/$iface/statistics/tx_bytes")
  else RX=0; TX=0; fi
}

# An alert is written ONCE when it turns on, and a RECOVERY line once when it turns off.
log_alert() {
  if [[ -z "${active_alerts[$1]:-}" ]]; then
    printf '%s | ALERT | %s\n' "$(date --iso-8601=seconds)" "$2" >> "$ALERTS"
    active_alerts[$1]=1
  fi
}
clear_alert() {
  if [[ -n "${active_alerts[$1]:-}" ]]; then
    printf '%s | RECOVERY | %s returned to normal\n' "$(date --iso-8601=seconds)" "$1" >> "$ALERTS"
    unset "active_alerts[$1]"
  fi
}

while true; do
  timestamp="$(date +%s)"

  # ---------- 1. measure ----------
  read_cpu
  mem_total=$(awk '/^MemTotal/ {print $2}' /proc/meminfo)
  mem_available=$(awk '/^MemAvailable/ {print $2}' /proc/meminfo)
  MEM=$(awk -v t="$mem_total" -v a="$mem_available" 'BEGIN{ if(t>0) printf "%.1f",100*(t-a)/t; else print 0 }')
  disk_used=$(num "$(df -P "$DATA_DIR" | awk 'NR==2 {gsub("%","",$5); print $5}')")
  disk_free=$(num "$(df -BG "$DATA_DIR" | awk 'NR==2 {gsub("G","",$4); print $4}')")
  LOAD=$(num "$(awk '{print $1}' /proc/loadavg)")

  read_network
  if (( prev_rx == 0 )); then RX_RATE=0; TX_RATE=0
  else RX_RATE=$(( (RX-prev_rx)/INTERVAL )); TX_RATE=$(( (TX-prev_tx)/INTERVAL )); fi
  (( RX_RATE < 0 )) && RX_RATE=0
  (( TX_RATE < 0 )) && TX_RATE=0
  prev_rx=$RX; prev_tx=$TX

  # Extra metric: zombie processes (state "Z" in ps). Normally 0.
  EXTRA=$(ps -eo stat= | awk '$1 ~ /^Z/ {n++} END {print n+0}')

  # Temperature only exists on real hardware. In a VM it stays "NA".
  TEMP="NA"
  if [[ -r /sys/class/thermal/thermal_zone0/temp ]]; then
    raw=$(cat /sys/class/thermal/thermal_zone0/temp 2>/dev/null || echo "")
    if [[ "$raw" =~ ^[0-9]+$ ]]; then TEMP=$(awk -v n="$raw" 'BEGIN{printf "%.1f", n/1000}'); fi
  fi

  # ---------- 2. alerts (threshold crossed / back to normal) ----------
  if over "$CPU" "$CPU_WARN"; then log_alert cpu "CPU usage ${CPU}% (threshold ${CPU_WARN}%)"; else clear_alert cpu; fi
  if over "$LOAD" "$LOAD_WARN"; then log_alert load "Load average ${LOAD} (threshold ${LOAD_WARN})"; else clear_alert load; fi
  if over "$MEM" "$MEM_WARN"; then log_alert memory "Memory usage ${MEM}% (threshold ${MEM_WARN}%)"; else clear_alert memory; fi
  if under "$disk_free" "$DISK_FREE_WARN_GB"; then log_alert disk "Free disk ${disk_free} GB (minimum ${DISK_FREE_WARN_GB} GB)"; else clear_alert disk; fi

  fever=0
  if [[ "$TEMP" != "NA" ]]; then
    if over "$TEMP" "$TEMP_WARN"; then fever=1; log_alert temperature "Temperature ${TEMP} C (threshold ${TEMP_WARN} C)"; else clear_alert temperature; fi
  else
    if over "$EXTRA" "$EXTRA_WARN"; then fever=1; log_alert zombies "Zombie processes ${EXTRA} (threshold ${EXTRA_WARN})"; else clear_alert zombies; fi
  fi

  # ---------- 3. mood: later lines override earlier ones, so the LAST one has top priority ----------
  # Priority (high -> low): scared, feverish, hungry, tired, worried, sleeping, happy
  mood="happy"

  if under "$CPU" "$SLEEP_CPU"; then sleep_count=$((sleep_count+1)); else sleep_count=0; fi
  if (( sleep_count >= SLEEP_SAMPLES )); then mood="sleeping"; fi

  # Worried: the brain's file is fresh (written within 2 minutes) and says "worried".
  if [[ -n "$(find "$PRED" -mmin -2 2>/dev/null)" ]] && grep -q '"status":"worried"' "$PRED" 2>/dev/null; then mood="worried"; fi

  if [[ -n "${active_alerts[cpu]:-}" || -n "${active_alerts[load]:-}" ]]; then mood="tired"; fi
  if [[ -n "${active_alerts[disk]:-}" ]]; then mood="hungry"; fi
  if (( fever == 1 )); then mood="feverish"; fi

  # Scared: the guard dog wrote the current time into the flag file recently.
  flag_ts=0
  if [[ -r "$FLAG" ]]; then flag_ts="$(cat "$FLAG" 2>/dev/null || echo 0)"; fi
  [[ "$flag_ts" =~ ^[0-9]+$ ]] || flag_ts=0
  if (( timestamp - flag_ts < SCARED_SECONDS )); then mood="scared"; fi

  # ---------- 4. save ----------
  printf '%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s\n' \
    "$timestamp" "$CPU" "$MEM" "$disk_used" "$disk_free" "$LOAD" "$RX_RATE" "$TX_RATE" "$TEMP" "$EXTRA" "$mood" >> "$HISTORY"

  temp_json="null"; [[ "$TEMP" != "NA" ]] && temp_json="$TEMP"
  printf '{"timestamp":%s,"cpu_percent":%s,"memory_percent":%s,"disk_used_percent":%s,"disk_free_gb":%s,"load1":%s,"net_rx_bps":%s,"net_tx_bps":%s,"temp_c":%s,"extra_metric":%s,"extra_label":"zombie_processes","environment":"%s","mood":"%s"}\n' \
    "$timestamp" "$CPU" "$MEM" "$disk_used" "$disk_free" "$LOAD" "$RX_RATE" "$TX_RATE" "$temp_json" "$EXTRA" "$ENV_TYPE" "$mood" > "$LATEST.tmp"
  mv "$LATEST.tmp" "$LATEST"          # write then rename, so the website never reads a half-written file

  sleep "$INTERVAL"
done