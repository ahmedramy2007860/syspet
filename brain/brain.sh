#!/usr/bin/env bash
# BRAIN: predict trouble in the next HORIZON_MINUTES using a straight-line trend.
# Reads data/history.csv, writes data/prediction.json.
# Test once:  ./brain/brain.sh --once
set -u
export LC_ALL=C
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$ROOT/config/settings.sh"
HISTORY="$DATA_DIR/history.csv"
OUT="$DATA_DIR/prediction.json"

predict_once() {
  # Feed awk the header line + the newest BRAIN_WINDOW rows.
  { head -n 1 "$HISTORY"; tail -n "$BRAIN_WINDOW" "$HISTORY"; } 2>/dev/null | awk -F, \
    -v now="$(date +%s)" -v interval="$INTERVAL" -v horizon="$HORIZON_MINUTES" \
    -v minsamples="$BRAIN_MIN_SAMPLES" -v cpuw="$CPU_WARN" -v memw="$MEM_WARN" \
    -v loadw="$LOAD_WARN" -v freew="$DISK_FREE_WARN_GB" '
  # slope = how much the value changes per sample (least-squares straight line)
  function slope(a,   i, sx, sy, sxy, sxx) {
    for (i = 1; i <= n; i++) { sx += i; sy += a[i]; sxy += i * a[i]; sxx += i * i }
    return (n * sxy - sx * sy) / (n * sxx - sx * sx)
  }
  # average of a[from..n]
  function mean(a, from,   i, s) {
    for (i = from; i <= n; i++) s += a[i]
    return s / (n - from + 1)
  }
  # Is this metric heading for its warning level? "up" = bad when high, "down" = bad when low.
  function test(label, unit, a, thr, dir,   s, r, p, mins, word) {
    if (found) return
    s = slope(a)                       # trend per sample
    r = mean(a, n - 5)                 # moving average of the last 6 samples = "now"
    p = r + s * steps                  # where the line will be in 30 minutes
    if (dir == "up")  { if (s > 0 && r < thr && p >= thr) found = 1 }
    else              { if (s < 0 && r > thr && p <= thr) found = 1 }
    if (!found) return
    metric = label; cur = r; thresh = thr; norm = mean(a, 1)
    pred = p; if (unit == "%" && pred > 100) pred = 100
    mins = (thr - r) / s * interval / 60
    word = (dir == "up") ? "increasing" : "decreasing"
    reason = sprintf("%s has been %s (now %.1f%s, normal %.1f%s, trend %+.2f%s per sample). At this pace it reaches its warning level of %s%s in about %.0f minutes, so the pet may be in trouble within %d minutes.", label, word, r, unit, norm, unit, s, unit, thr, unit, mins, horizon)
  }
  NR == 1 { for (i = 1; i <= NF; i++) col[$i] = i; next }   # remember column positions by NAME
  $1 !~ /^[0-9]+$/ { next }                                  # skip anything that is not a data row
  { n++
    cpu[n] = $(col["cpu_percent"]);  mem[n] = $(col["memory_percent"])
    load[n] = $(col["load1"]);       free[n] = $(col["disk_free_gb"]) }
  END {
    steps = horizon * 60 / interval                          # samples in 30 minutes
    if (!("cpu_percent" in col) || !("disk_free_gb" in col)) {
      printf "{\"timestamp\":%.0f,\"status\":\"insufficient_data\",\"samples\":0,\"horizon_minutes\":%d,\"reason\":\"history.csv header not recognised.\"}\n", now, horizon; exit }
    if (n < minsamples) {
      printf "{\"timestamp\":%.0f,\"status\":\"insufficient_data\",\"samples\":%d,\"horizon_minutes\":%d,\"reason\":\"Need at least %d measurements, only %d recorded so far. No prediction made.\"}\n", now, n, horizon, minsamples, n; exit }
    test("CPU usage", "%", cpu, cpuw, "up")
    test("Memory usage", "%", mem, memw, "up")
    test("Load average", "", load, loadw, "up")
    test("Free disk space", " GB", free, freew, "down")
    if (found)
      printf "{\"timestamp\":%.0f,\"status\":\"worried\",\"metric\":\"%s\",\"current\":%.1f,\"predicted\":%.1f,\"threshold\":%s,\"normal\":%.1f,\"samples\":%d,\"horizon_minutes\":%d,\"reason\":\"%s\"}\n", now, metric, cur, pred, thresh, norm, n, horizon, reason
    else
      printf "{\"timestamp\":%.0f,\"status\":\"stable\",\"samples\":%d,\"horizon_minutes\":%d,\"reason\":\"No metric is heading for its warning level within the next %d minutes (CPU now %.1f%%, normal %.1f%%).\"}\n", now, n, horizon, horizon, mean(cpu, n - 5), mean(cpu, 1)
  }' > "$OUT.tmp" && mv "$OUT.tmp" "$OUT"
}

if [[ "${1:-}" == "--once" ]]; then predict_once; cat "$OUT"; exit 0; fi
while true; do predict_once; sleep "$BRAIN_INTERVAL"; done