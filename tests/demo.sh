#!/usr/bin/env bash
# LIVE DEMO / STRESS DIARY helper. Triggers ONE real condition on this machine, watches the
# pet's mood in data/latest.json, then cleans up after itself.
# Usage:  ./tests/demo.sh tired | feverish | hungry | scared-file | scared-port | sleeping | worried | memory
# Needs ./start.sh to be running. Keep the website open next to a terminal and take your screenshot
# when the script prints  SEEN  (the screenshot must show username@hostname).
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$ROOT/config/settings.sh"
LATEST="$DATA_DIR/latest.json"; HIST="$DATA_DIR/history.csv"; BIG="$DATA_DIR/big.tmp"
START_TIME="$(date '+%Y-%m-%d %H:%M:%S')"; START_EPOCH="$(date +%s)"
trap 'kill $(jobs -p) 2>/dev/null; rm -f "$BIG"' EXIT       # always clean up, even on Ctrl+C

mood_now() { grep -o '"mood":"[a-z]*"' "$LATEST" 2>/dev/null | cut -d'"' -f4; }
wait_for() {   # wait_for MOOD MAX_SECONDS : print the pet's mood every 3 s until it matches
  local want="$1" max="$2" m t=0
  while (( t < max )); do
    m="$(mood_now)"; echo "  $(date +%T)  pet mood: ${m:-?}"
    if [[ "$m" == "$want" ]]; then echo "  >>> SEEN: $want. Take your screenshot NOW (the stress stays on for 15 more seconds)."; RESULT=0; sleep 15; return 0; fi
    sleep 3; t=$((t+3))
  done
  echo "  >>> NOT SEEN: the pet never reached '$want' within $max seconds."; RESULT=1; return 1
}
need_running() {
  [[ -s "$LATEST" ]] && (( $(date +%s) - $(stat -c %Y "$LATEST") < 30 )) || { echo "The collector is not running. Run ./start.sh first."; exit 1; }
}

RESULT=1
need_running
echo "=== demo: ${1:-?}   started $START_TIME   (mood before: $(mood_now)) ==="
case "${1:-}" in
  tired)
    echo "Starting one 'yes' process per CPU core. Stops by itself."
    for i in $(seq "$(nproc)"); do yes > /dev/null & done
    wait_for tired 60 ;;
  feverish)
    if [[ -r /sys/class/thermal/thermal_zone0/temp ]]; then echo "NOTE: this machine has a temperature sensor, so Feverish needs real heat, not zombies."; fi
    echo "Creating 5 zombie processes (finished children that nobody collects) for 60 seconds."
    python3 -c 'import os,time; [os.fork() or os._exit(0) for _ in range(5)]; time.sleep(60)' &
    wait_for feverish 45 ;;
  hungry)
    free=$(df -BG "$DATA_DIR" | awk 'NR==2 {gsub("G","",$4); print $4}')
    need=$(( free - DISK_FREE_WARN_GB + 1 ))
    if (( need < 1 )); then echo "Free disk is already at or below the limit ($free GB)."; exit 1; fi
    if (( need > 20 )); then echo "Free disk is $free GB, so this would need a ${need} GB file. Too big for a demo."; echo "Temporarily set DISK_FREE_WARN_GB=$(( free - 3 )) in config/settings.sh, run ./stop.sh && ./start.sh, try again, then put the old value back."; exit 1; fi
    echo "Free disk now: ${free} GB, limit ${DISK_FREE_WARN_GB} GB. Creating a ${need} GB file: $BIG  (deleted afterwards)"
    fallocate -l "${need}G" "$BIG" || { echo "fallocate failed"; exit 1; }
    wait_for hungry 45 ;;
  scared-file)
    pgrep -f guard/guard.sh >/dev/null || { echo "The guard dog is not running (./start.sh)."; exit 1; }
    echo "Changing the watched file. The guard dog checks every ${GUARD_INTERVAL} seconds, so wait a little."
    echo "edited at $START_TIME" >> "$DATA_DIR/watch_me.txt"
    wait_for scared $(( GUARD_INTERVAL + 30 ))
    echo "The pet calms down ${SCARED_SECONDS} seconds after the event." ;;
  scared-port)
    pgrep -f guard/guard.sh >/dev/null || { echo "The guard dog is not running (./start.sh)."; exit 1; }
    echo "Opening a harmless test port 9999 on localhost only."
    python3 -m http.server 9999 --bind 127.0.0.1 >/dev/null 2>&1 &
    wait_for scared $(( GUARD_INTERVAL + 30 )) ;;
  sleeping)
    echo "Do nothing. The pet sleeps after ${SLEEP_MINUTES} minutes with CPU at or below ${SLEEP_CPU}%."
    wait_for sleeping $(( SLEEP_MINUTES * 60 + 60 )) ;;
  worried)
    echo "Ramping the CPU slowly from 10% to 60% of one core over 3 minutes (stays under the Tired limit)."
    echo "The brain runs every ${BRAIN_INTERVAL} s, so the pet needs about 1-3 minutes to turn worried."
    python3 - <<'PY' &
import time
def burn(duty, seconds):              # busy for `duty` of every 0.1 s
    end = time.time() + seconds
    while time.time() < end:
        t = time.time()
        while time.time() - t < 0.1 * duty: pass
        time.sleep(0.1 * (1 - duty))
for d in (0.1, 0.2, 0.3, 0.4, 0.5, 0.6): burn(d, 30)
PY
    wait_for worried 300 ;;
  memory)
    total_kb=$(awk '/^MemTotal/ {print $2}' /proc/meminfo); avail_kb=$(awk '/^MemAvailable/ {print $2}' /proc/meminfo)
    used_kb=$(( total_kb - avail_kb )); target_kb=$(( total_kb * (MEM_WARN + 3) / 100 ))
    mb=$(( (target_kb - used_kb) / 1024 + 1 ))
    if (( mb < 1 )); then echo "Memory is already above the limit."; exit 1; fi
    if (( mb * 1024 > avail_kb - 300 * 1024 )); then echo "Not safe: needs $mb MB but only $((avail_kb/1024)) MB is available."; exit 1; fi
    echo "Memory now: $(( used_kb * 100 / total_kb ))%, limit ${MEM_WARN}%. Holding $mb MB for 40 seconds."
    LINES_BEFORE=$(wc -l < "$DATA_DIR/alerts.log")
    python3 -c "import time; x = bytearray($mb*1024*1024); x[::4096] = b'1' * len(x[::4096]); time.sleep(40)" &
    for i in 1 2 3 4 5 6 7 8; do
      sleep 5; echo "  $(date +%T)  newest history row: $(tail -n 1 "$HIST" | cut -d, -f1-3)"
      if tail -n +$((LINES_BEFORE+1)) "$DATA_DIR/alerts.log" | grep -q "Memory usage"; then echo "  >>> SEEN: memory alert in alerts.log"; RESULT=0; sleep 10; break; fi
    done
    echo "NOTE: the PDF's mood table has no memory mood, so the pet's face may not change. The alert + history lines are your evidence." ;;
  *) echo "Usage: $0 tired|feverish|hungry|scared-file|scared-port|sleeping|worried|memory"; exit 1 ;;
esac

END_TIME="$(date '+%Y-%m-%d %H:%M:%S')"
echo
echo "=== Copy this into your stress diary ==="
echo "Commands: ./tests/demo.sh ${1}       Start: $START_TIME   End: $END_TIME"
echo "--- alerts.log (new lines) ---";  tail -n 6 "$DATA_DIR/alerts.log"
echo "--- security.log (last lines) ---"; tail -n 3 "$DATA_DIR/security.log" 2>/dev/null
echo "--- history.csv (matching lines) ---"; head -n 1 "$HIST"; awk -F, -v s="$START_EPOCH" '$1 >= s' "$HIST" | awk 'NR%2==1' | tail -n 15
echo "(Now wait about a minute for the pet to go back to normal.)"
exit $RESULT
