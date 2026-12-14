# Cheat sheet for the lab discussion (25 min: demo 5, live change 10, explain-a-line 10)

## Demo script (5 min)
1. `./start.sh`, open `localhost:8080`, terminal visible with `username@hostname`.
2. `./tests/demo.sh tired`, then `./tests/demo.sh scared-file`. Say what each file does while the pet changes.
3. `./tests/run_tests.sh` if time allows.

## Live changes: where to type
| Task | Edit |
|---|---|
| Change the log interval | `INTERVAL=2` in `config/settings.sh`, then `./stop.sh && ./start.sh` |
| Change a threshold | the number in `config/settings.sh`, restart |
| Add a new mood ("bored") | 1) `web/app.js` add a row in `MOODS`; 2) `web/style.css` add `body[data-mood="bored"] { --mood: #ff00ff; }`; 3) `collector/collector.sh` add `if <rule>; then mood="bored"; fi` at the right place (later lines win) |
| Sleep after midnight | settings: `QUIET_START=0` and `QUIET_END=6`. In `collector.sh`, right after the `sleep_count` lines: `hour=$((10#$(date +%H))); if (( hour >= QUIET_START && hour < QUIET_END )); then mood="sleeping"; fi`. (The VM clock is UTC unless changed.) |
| Alert on a new metric (no CSV change) | in the alerts block: `procs=$(ps -e --no-headers \| wc -l); if over "$procs" 300; then log_alert procs "Processes $procs (threshold 300)"; else clear_alert procs; fi` |
| Make memory change the mood | `collector.sh`: `[[ -n "${active_alerts[memory]:-}" ]] && mood="tired"` next to the tired line |
| A new CSV column | header, the `printf` row, `latest.json` printf, `app.js`, report: **all five**, then move the old history file |

After a change: `./tests/run_tests.sh` and `./tests/demo.sh <mood>`.

## Explain-a-line: the lines most likely to be asked
**collector.sh**
- `set -u`: using an unset variable is an error (no `set -e`, so one failed measurement does not stop us).
- `export LC_ALL=C`: awk prints `0.4` with a dot, not a comma.
- `read -r _ user nice system idle ... < /proc/stat`: first line of `/proc/stat` has CPU time counters since boot.
- CPU % = `100*(total-idle)/total` using the **difference** between two samples.
- `MemAvailable` (not MemFree): memory that programs can still get.
- `df -P` / `df -BG`: used percent / free gigabytes of the disk holding `data/`.
- `ps -eo stat= | awk '$1 ~ /^Z/'`: counts zombies (state Z).
- `declare -A active_alerts`: associative array = which alerts are on now; this is how we write an alert once and a RECOVERY once.
- `over()` / `under()`: awk does the decimal comparison because bash only compares integers.
- Mood block: start `happy`; each later `if` overrides, so the last has top priority.
- `find "$PRED" -mmin -2`: is the brain's file newer than 2 minutes (not stale).
- `mv latest.json.tmp latest.json`: write then rename, the website never reads half a file.

**brain.sh**: `slope()` = least-squares line (change per sample); `mean(a, n-5)` = moving average of 6 samples; `p = r + s*steps`; `steps = horizon*60/interval`; `n < minsamples` = refuse to predict.

**check.sh**: `ss -H -tuln` lists listening ports; `grep -Fxq` exact match against the known list; `sha256sum -c ... --status` returns failure if the file changed; `journalctl --since` reads recent logs (needs permission).

**server.py**: `SimpleHTTPRequestHandler` serves `web/`; `do_GET` routes `/api/*` to JSON; it only reads `data/`; `stale` if the last row is older than 30 s.

**app.js**: `MOODS` table; `fetch(path, {cache:"no-store"})`; `setInterval(refresh, 3000)`; every missing value shows "—", never a fake number; `document.body.dataset.mood` lets CSS colour the face.

## Questions about parts you did not build (prepare one sentence each)
- Why CSV and not JSON Lines? Why zombies as the extra metric? Why is Scared the top priority?
- How does the brain avoid guessing? What does it get wrong? What would you change with more data?
- Why is the high-CPU check "information only"? Why is the guard dog read-only?
- What does the page do when the collector stops?
