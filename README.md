# SysPet: Your computer has feelings

SysPet watches an **Ubuntu VM** and turns its health into a pet that lives on a web page.
It measures the VM it runs in, **not** the Mac that hosts it. The page says so.

> DRAFT. The structure and commands come from our code. Names, "who drew which face" and the
> final wording must be filled in / rewritten by the team. Do not claim anything we did not do.

## 1. Team and ownership (PDF: write the owner of each part)

| Part | What it is | Owner | Main files |
|---|---|---|---|
| Senses | collects and logs metrics, writes alerts | ______ | `collector/collector.sh`, `config/settings.sh` |
| Face (and skeleton) | web page, report, Git branches, README | ______ | `web/*`, `server.py`, `reports/generate_report.py` |
| Brain | predicts trouble in the next 30 minutes | ______ | `brain/brain.sh` |
| Guard Dog | defensive security checks | ______ | `guard/guard.sh`, `guard/check.sh` |

(Team of 3: one member owns two parts. Everybody must understand every part.)

## 2. The creature

Name: **Scarabey** (a scarab beetle in a fez with a mustache). *Status: ______ (registered with TA on ____ / name taken, new name: ____)*

### Face credits (PDF: every member draws at least one face and the README says who)

| Mood | ASCII face | Drawn by |
|---|---|---|
| Happy | `(^_^)` | ______ |
| Tired | `(-_-)z` | ______ |
| Hungry | `(o_o)~` | ______ |
| Feverish | `(>_<)` | ______ |
| Scared | `(O_O)!` | ______ |
| Worried | `(._.)?` | ______ |
| Sleeping | `(u_u)` | ______ |

## 3. What it does

- **Senses** measures CPU, memory, disk (used and free), load, network speed, temperature (if a sensor exists) and **zombie processes** (our extra metric for VMs) every 5 seconds and appends one line to `data/history.csv`.
- **Alerts** go to `data/alerts.log` once when a threshold is crossed and once more when it recovers.
- **Brain** studies the recent history and predicts trouble within 30 minutes, with a reason. It refuses to guess without enough data.
- **Guard Dog** runs four read-only checks: new listening ports, failed logins, unknown high-CPU processes, changed file (sha256sum).
- **Face** shows the pet (7 moods), live numbers, the last 5 alerts, security events, the prediction and a last-hour report.

## 4. Requirements (Ubuntu)

```bash
sudo apt update
sudo apt install -y python3 iproute2 procps coreutils gawk git
```
(`systemd-detect-virt`, `journalctl`, `df`, `free`, `ss`, `sha256sum` come with Ubuntu.) No Docker, no Node, no frameworks.

## 5. Run it (no Docker)

```bash
cd ~/syspet
chmod +x start.sh stop.sh collector/*.sh brain/*.sh guard/*.sh tests/*.sh reports/*.py
./start.sh          # starts collector, brain, guard dog, web server
```
Each part can also be started alone (open one terminal each):
```bash
./collector/collector.sh        # Senses
./brain/brain.sh                # Brain  (add --once to run one prediction and exit)
./guard/guard.sh                # Guard Dog  (./guard/check.sh runs the checks once)
python3 server.py               # Face server on port 8080
```
**Stop:** `./stop.sh`   (or Ctrl+C in each terminal).

**View the website:** in VS Code Remote-SSH it is forwarded, so open `http://localhost:8080` on your Mac.
Otherwise use the VM address: `hostname -I`, then `http://<that address>:8080`.

**Report of the last hour:** open `http://localhost:8080/report` (rebuilt each time) or run
`python3 reports/generate_report.py` and open `reports/last_hour.html`.

## 6. Test everything

### 6.1 One command, about 1 minute (safe, uses a throw-away folder in /tmp)
```bash
./tests/run_tests.sh
```
It checks all seven moods, mood priority, alert-once, alert recovery, the CSV format, the Brain (rising / flat / too little data / no file), the Guard Dog checks, and, if `./start.sh` is running, the website routes and the report.
The last line is `RESULT: N passed, N failed, N skipped`. **Only trust a result you saw yourself.**

### 6.2 Live demo of each mood (what you show the TA and screenshot)
Keep the website open, `./start.sh` running, and a terminal visible that shows `username@hostname`.

| Mood | Command | What happens | Back to normal |
|---|---|---|---|
| Tired | `./tests/demo.sh tired` | one `yes` per core burns the CPU | stops by itself, about 1 minute |
| Feverish | `./tests/demo.sh feverish` | 5 zombie processes for 60 s (VM has no temperature) | after 60 s |
| Hungry | `./tests/demo.sh hungry` | creates a `big.tmp` file until free disk is under the limit | file deleted by the script |
| Scared (file) | `./tests/demo.sh scared-file` | edits `data/watch_me.txt`, guard dog sees the new sha256 | calm after 120 s |
| Scared (port) | `./tests/demo.sh scared-port` | opens test port 9999 on localhost | calm after 120 s |
| Sleeping | `./tests/demo.sh sleeping` | do nothing for 3 minutes | any activity |
| Worried | `./tests/demo.sh worried` | CPU slowly rises for 3 minutes, brain predicts trouble | stops by itself |
| (memory) | `./tests/demo.sh memory` | holds extra RAM for 40 s. Raises a memory alert (no mood is defined for memory) | after 40 s |

The script prints `SEEN` when the pet reached the mood (take the screenshot then) and prints the **history lines for your stress diary** at the end.
If it prints `NOT SEEN`, that is a real bug or a wrong threshold. Keep the screenshot: it is a bug-story candidate.

### 6.3 Test the Brain by hand
`./brain/brain.sh --once` prints the prediction. To see each case with **sample** data, run `./tests/run_tests.sh` (section 4). Sample files are marked as sample in the script and live only in `/tmp`.

### 6.4 Test the Guard Dog by hand
- **Changed file:** `echo hi >> data/watch_me.txt`, wait up to 30 s, then `tail data/security.log`.
- **New port:** `python3 -m http.server 9999 --bind 127.0.0.1` in a second terminal, wait up to 30 s, Ctrl+C afterwards.
- **High-CPU process:** `yes > /dev/null &`, wait, `tail data/security.log`, then `pkill yes`. (Information only, the pet does not get scared.)
- **Failed login:** `ssh nosuchuser@localhost` and type a wrong password 3 times. Reading the journal may need permission: `sudo usermod -aG systemd-journal $USER`, then log out and in. This only allows reading logs.
These only touch your own machine. Nothing is scanned or attacked.

## 7. Common errors

| Problem | Fix |
|---|---|
| Page shows old design or "—" | an old process is still running. `./stop.sh`, then `./start.sh`, then hard-refresh (Cmd+Shift+R) |
| `Address already in use` in `data/server.out` | `./stop.sh`; check `ss -ltnp \| grep 8080` and `kill` that PID |
| `history.csv has an old format` | `mkdir -p data/old && mv data/history.csv data/old/` and start again |
| Brain says "Not enough history yet" | normal for the first 2.5 minutes (needs 30 rows) |
| `Permission denied` when running a script | `chmod +x <file>` |
| Dates are wrong (Dec 14 instead of today) | `sudo timedatectl set-ntp true`, then `date` |
| No failed logins ever appear | your user cannot read the journal (see 6.4) |
| Temperature shows "No sensor (VM)" | expected in a VM; zombies are used instead |

## 8. Folder structure

```
syspet/
├── collector/collector.sh      Senses: measure, alerts, mood
├── brain/brain.sh              Brain: trend prediction
├── guard/guard.sh, check.sh    Guard Dog: loop + four checks
├── web/                        Face: index.html, style.css, app.js
├── server.py                   tiny web server + /api/* routes (read-only)
├── reports/generate_report.py  last-hour HTML report
├── config/settings.sh          ALL intervals and thresholds
├── tests/                      run_tests.sh, demo.sh, baseline.sh
├── data/                       history.csv, latest.json, alerts.log, security.log, prediction.json (not in Git)
├── evidence/                   stress-diary/, bug-stories.md, decisions.md
├── docs/                       GIT_WORKFLOW.md, CHEATSHEET.md
├── DESIGN.md, AI_LOG.md, README.md
└── start.sh, stop.sh
```

## 9. Git

One branch per part: `senses`, `face`, `brain`, `guard-dog`, merged into `main` by pull request that a teammate reviews. See `docs/GIT_WORKFLOW.md`.

## 10. Docker

Not part of this version (see DESIGN.md section 12). Paths come from `DATA_DIR`, nothing needs root, and the guard checks are read-only, so containers can be added later.
