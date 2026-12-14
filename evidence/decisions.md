# Decision log

| Component | Options we considered | Our choice | Why |
| --- | --- | --- | --- |
| Log format | CSV with header; JSON Lines; InfluxDB (bonus) | CSV with header, `NA` for missing | `awk` reads it directly, it opens cleanly in a spreadsheet, and the header lets scripts find columns by name. |
| Senses | One big script; separate scripts per metric | One collector loop in Bash | Simple to explain in the demo, reads `/proc` and `/sys` directly, and spawns very few extra processes. |
| Extra metric (VM has no temperature) | Zombie processes; open files; logged-in users; USB devices | Zombie processes | Normal value is `0`, easy to trigger safely, and clear to read. |
| Face / data transfer | Read files in the browser; WebSocket; small server with JSON routes polled every 3 s | Python server + polling | `file://` blocks `fetch`, and polling is the simplest option while the server only reads files. |
| Face / design | React or a framework; plain HTML/CSS/JS | Plain HTML/CSS/JS | Keeps the stack lightweight so every line can be explained in the discussion. |
| Mood priority | First match wins; last match wins; score | Last `if` wins, order `scared > feverish > hungry > tired > worried > sleeping > happy` | Safety and hardware danger matter most, with idle least; Python-free and easy to adjust. |
| Brain | Moving average only; linear trend; machine learning | Moving average (now) + least-squares trend, refuses with `< 30` rows | Explainable in one minute, works with `awk`, and needs no training data. |
| Guard Dog | All four checks; only two | All four, all read-only, no root | Covers the required checks and stays safe on our VM so high CPU from stress tests does not look like attacks. |
| Alerts | Log every sample; log on change | Log on change, plus `RECOVERY` | Prevents `alerts.log` from filling up every few seconds. |
| Git | Everyone on `main`; branch per part | Branch per part + reviewed pull requests | Keeps the history organized and makes each member's ownership clear. |
| Docker | Build Compose now; leave for later | Not built in this version | We ran directly on the VM for local testing and skipped Compose for this submission. |

## Decisions we changed later

| Date | What changed | Why |
| --- | --- | --- |
| 2026-12-20 | Archived old `history.csv` format and synced `main` after merging PR #1 | Overlapping collectors and mixed column formats broke parsing, so we locked in one schema and pushed the final state to GitHub. |
| 2026-12-22 | Kept running and syncing on the Ubuntu VM without `docker compose up` | Our live demo and logs were already verified on `192.168.64.5:8080`, so we focused on finishing evidence and Git sync first. |