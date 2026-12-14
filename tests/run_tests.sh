#!/usr/bin/env bash
# AUTOMATIC TESTS (about 1 minute). Safe: every test uses a throw-away folder in /tmp,
# so your real data/ is never touched. Run:  ./tests/run_tests.sh
# How it works: it starts the real collector / brain / guard scripts for a few seconds with
# special settings (for example CPU_WARN=0 means "CPU is always over the limit") and checks the result.
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PASS=0; FAIL=0; SKIP=0
ok()   { echo "  PASS  $1"; PASS=$((PASS+1)); }
bad()  { echo "  FAIL  $1   -> $2"; FAIL=$((FAIL+1)); }
skip() { echo "  SKIP  $1   -> $2"; SKIP=$((SKIP+1)); }
check() { if [[ "$2" == "$3" ]]; then ok "$1"; else bad "$1" "expected '$2', got '${3:-nothing}'"; fi; }
fresh()   { T="$(mktemp -d /tmp/syspet_test.XXXXXX)"; }                       # new empty data folder
mood_of() { grep -o '"mood":"[a-z]*"' "$T/latest.json" 2>/dev/null | cut -d'"' -f4; }
field()   { grep -o "\"$1\":\"[^\"]*\"" "$T/prediction.json" 2>/dev/null | cut -d'"' -f4; }

# run_collector SECONDS [SETTING=value ...]  -> runs collector.sh in $T, then stops it
run_collector() {
  local secs="$1"; shift
  env DATA_DIR="$T" INTERVAL=1 SLEEP_MINUTES=60 DISK_FREE_WARN_GB=0 "$@" "$ROOT/collector/collector.sh" >/dev/null 2>"$T/err.txt" &
  local pid=$!
  sleep "$secs"; kill "$pid" 2>/dev/null; wait "$pid" 2>/dev/null
}
# sample_history FILE CPU_START CPU_STEP ROWS -> fake history (SAMPLE DATA, clearly not real measurements)
sample_history() {
  awk -v c0="$2" -v st="$3" -v rows="$4" 'BEGIN{
    print "timestamp,cpu_percent,memory_percent,disk_used_percent,disk_free_gb,load1,net_rx_bps,net_tx_bps,temp_c,extra_metric,mood";
    for(i=0;i<rows;i++) printf "%d,%.1f,40,50,20,0.5,0,0,NA,0,happy\n", 1000000000+i*5, c0+i*st }' > "$1"
}

echo "== 1. The seven moods (a collector runs 3 seconds per test) =="
fresh; run_collector 3;                                          check "HAPPY    everything normal"            happy    "$(mood_of)"
fresh; run_collector 3 CPU_WARN=0;                               check "TIRED    CPU over its threshold"       tired    "$(mood_of)"
fresh; run_collector 3 LOAD_WARN=0;                              check "TIRED    load average over threshold"  tired    "$(mood_of)"
fresh; run_collector 3 DISK_FREE_WARN_GB=100000;                 check "HUNGRY   free disk below minimum"      hungry   "$(mood_of)"
fresh; run_collector 3 TEMP_WARN=0 EXTRA_WARN=0;                 check "FEVERISH temperature / zombies high"   feverish "$(mood_of)"
fresh; date +%s > "$T/security_event.flag"; run_collector 3;     check "SCARED   guard dog flag is fresh"      scared   "$(mood_of)"
fresh; echo '{"status":"worried"}' > "$T/prediction.json"; run_collector 3
                                                                 check "WORRIED  brain says worried"           worried  "$(mood_of)"
fresh; run_collector 3 SLEEP_MINUTES=0;                          check "SLEEPING idle long enough"             sleeping "$(mood_of)"

echo "== 2. Mood priority (two conditions at once; the higher one must win) =="
fresh; date +%s > "$T/security_event.flag"; run_collector 3 TEMP_WARN=0 EXTRA_WARN=0
check "scared beats feverish" scared "$(mood_of)"
fresh; run_collector 3 TEMP_WARN=0 EXTRA_WARN=0 DISK_FREE_WARN_GB=100000 CPU_WARN=0
check "feverish beats hungry and tired" feverish "$(mood_of)"
fresh; run_collector 3 DISK_FREE_WARN_GB=100000 CPU_WARN=0
check "hungry beats tired" hungry "$(mood_of)"
fresh; echo '{"status":"worried"}' > "$T/prediction.json"; run_collector 3 CPU_WARN=0
check "tired beats worried" tired "$(mood_of)"

echo "== 3. Alerts, history file, validation =="
fresh; run_collector 5 CPU_WARN=0
check "alert written ONCE while the condition stays on (5 samples)" 1 "$(grep -c 'ALERT | CPU usage' "$T/alerts.log")"
grep -q 'ALERT | CPU usage .*threshold' "$T/alerts.log" && ok "alert line has time, type, value and threshold" || bad "alert format" "$(cat "$T/alerts.log" 2>/dev/null)"
check "history.csv: every row has 11 columns" 0 "$(awk -F, 'NR>1 && NF!=11 {b++} END{print b+0}' "$T/history.csv")"
check "history.csv: no NaN or empty cells" 0 "$(awk -F, 'NR>1 && ($0 ~ /[Nn]a[Nn]/ || $0 ~ /,,/) {b++} END{print b+0}' "$T/history.csv")"
check "collector printed no error text" "" "$(cat "$T/err.txt")"
# Recovery: make the CPU busy for ~3 seconds, then stop. Expect ALERT first, RECOVERY later.
fresh
( sleep 2; for i in $(seq "$(nproc)"); do timeout 3 yes > /dev/null & done; wait ) &
run_collector 9 CPU_WARN=30
check "alert appears when the CPU gets busy" 1 "$(grep -c 'ALERT | CPU usage' "$T/alerts.log")"
check "RECOVERY line appears when the CPU calms down" 1 "$(grep -c 'RECOVERY | cpu' "$T/alerts.log")"
wait 2>/dev/null
echo "   alerts.log of this test:"; sed 's/^/     /' "$T/alerts.log"

echo "== 4. Brain (SAMPLE data, not real measurements) =="
fresh; sample_history "$T/history.csv" 10 0.5 60; DATA_DIR="$T" "$ROOT/brain/brain.sh" --once >/dev/null
check "rising CPU 10%->39.5%  => worried"  worried "$(field status)"
check "...and it names the responsible metric" "CPU usage" "$(field metric)"
echo "   reason: $(grep -o '"reason":"[^"]*"' "$T/prediction.json" | cut -d'"' -f4)"
fresh; sample_history "$T/history.csv" 10 0 60; DATA_DIR="$T" "$ROOT/brain/brain.sh" --once >/dev/null
check "flat CPU 10%           => stable"   stable "$(field status)"
fresh; sample_history "$T/history.csv" 10 0.5 5; DATA_DIR="$T" "$ROOT/brain/brain.sh" --once >/dev/null
check "only 5 rows            => insufficient_data (no guess)" insufficient_data "$(field status)"
fresh; DATA_DIR="$T" "$ROOT/brain/brain.sh" --once >/dev/null 2>&1; check "no history file       => no crash, writes a file" 1 "$([[ -s "$T/prediction.json" ]] && echo 1 || echo 0)"

echo "== 5. Guard Dog =="
fresh; DATA_DIR="$T" "$ROOT/guard/check.sh"                       # first run only learns what is normal
check "first run creates NO security event" 0 "$(grep -c . "$T/security.log")"
echo "edited" >> "$T/watch_me.txt"; DATA_DIR="$T" "$ROOT/guard/check.sh"
grep -q FILE_CHANGED "$T/security.log" && ok "file change detected by sha256sum" || bad "file change" "no FILE_CHANGED in security.log"
[[ -s "$T/security_event.flag" ]] && ok "...and the scared flag was written" || bad "scared flag" "flag file missing"
DATA_DIR="$T" "$ROOT/guard/check.sh"
check "same change is reported only once" 1 "$(grep -c FILE_CHANGED "$T/security.log")"
yes > /dev/null & YPID=$!; sleep 2; DATA_DIR="$T" "$ROOT/guard/check.sh"; kill $YPID 2>/dev/null; wait $YPID 2>/dev/null
grep -q HIGH_CPU_PROCESS "$T/security.log" && ok "unknown high-CPU process detected (yes)" || bad "high-CPU process" "nothing in security.log"
if command -v ss >/dev/null; then
  fresh; DATA_DIR="$T" "$ROOT/guard/check.sh"
  python3 -m http.server 18765 --bind 127.0.0.1 >/dev/null 2>&1 & SPID=$!; sleep 1
  DATA_DIR="$T" "$ROOT/guard/check.sh"; kill $SPID 2>/dev/null; wait $SPID 2>/dev/null
  grep -q NEW_LISTENING_PORT "$T/security.log" && ok "new listening port detected (18765)" || bad "new port" "nothing in security.log"
else skip "new listening port" "the 'ss' command is missing (sudo apt install iproute2)"; fi
skip "failed login" "manual test: see README, 'Test the Guard Dog' (needs permission to read the journal)"

echo "== 6. Live system (only if you started ./start.sh) =="
if curl -s -m 3 localhost:8080/api/latest >/dev/null 2>&1; then
  for r in latest history prediction alerts security; do
    check "/api/$r answers 200" 200 "$(curl -s -o /dev/null -m 5 -w '%{http_code}' localhost:8080/api/$r)"; done
  check "/report answers 200" 200 "$(curl -s -o /dev/null -m 30 -w '%{http_code}' localhost:8080/report)"
  grep -q '<svg' "$ROOT/reports/last_hour.html" 2>/dev/null && ok "report contains a chart and real rows" || bad "report" "no <svg> chart (is the collector running?)"
else skip "website and report" "server not running. Run ./start.sh, wait a minute, run this test again"; fi

rm -rf /tmp/syspet_test.*
echo; echo "RESULT: $PASS passed, $FAIL failed, $SKIP skipped"
exit $(( FAIL > 0 ))
