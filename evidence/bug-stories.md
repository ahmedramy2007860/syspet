# Bug stories (3 per team)

**Only keep a story if it happened to your team and you have the screenshot. Write "what I thought" honestly in your own words.**
If you hit a different real bug (for example a mood that did not change in `demo.sh`), use that instead.

## Bug 1: Port 8080 / SSH tunnel collision
- Who: Ahmed Ramy  Date: 2026-12-19
- Screenshot: terminal `bind [127.0.0.1]:8080: Address already in use`
- What I thought: The backend server was down or not listening.
- What it really was: `server.py` was already running on `0.0.0.0:8080`, and `-L` port forwarding was run from inside the VM session.
- The fix: Opened `http://192.168.64.5:8080` directly (and used `127.0.0.1:18080` for local forwarding).
- What I learned: Check where the shell is running before setting up local port tunnels.

## Bug 2: Two different history formats and timestamps
- Who: Ahmed Ramy  Date: 2026-12-20
- Screenshot / terminal output: `evidence/stress-diary/run_*.txt` (`head -3 data/history.csv` showed `timestamp,cpu,mem,disk,load` with dates like `2026-12-14 00:03:22`, while the new collector expects 11 columns and epoch seconds)
- What I thought: The collector was only double-printing lines.
- What it really was: An old collector wrote the old format (and overlapping `collector.sh` processes also caused duplicate rows during stress logging); scripts disagreed about column names and time format.
- The fix: Old file archived to `data/old/`; collector now refuses to append to a file with a different header and prints a clear message; brain finds columns by name; stopped duplicate `collector.sh` instances with `./stop.sh` and restarted cleanly.
- What I learned: Enforce a single schema/header check and verify no stray background collectors remain running.

## Bug 3: Old guard dog kept running and repeated alerts
- Who: Ahmed Ramy  Date: 2026-12-20
- Screenshot: `evidence/screenshots/guard_repeat.png` ("Last 5 alerts" kept showing `GUARD ALERT: Listening ports changed!` and `watch_me.txt was modified!` even after the new scripts were installed)
- What I thought: The dashboard or `server.py` was caching stale alerts from disk.
- What it really was: The old `guard.sh` process was still running (and compared the whole `ss` output every 15 s, so it repeated forever). Stopping with `stop.sh` did not kill it because it had been started in a different way.
- The fix: Kill every old process (`ps -eo pid,args | grep guard`), keep one guard (`guard.sh` calling `check.sh`), remember events once; `stop.sh` now uses short patterns.
- What I learned: Always check live PIDs/command lines when stopping background daemons so old loops do not survive restarts.