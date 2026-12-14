# Decision log

> DRAFT. The options and choices below describe what our code does. **Rewrite the "why" in your own words** (the PDF wants your reasoning). Delete a row you cannot defend.

| Component | Options we considered | Our choice | Why (rewrite in own words) |
|---|---|---|---|
| Log format | CSV with header; JSON Lines; InfluxDB (bonus) | CSV with header, `NA` for missing | awk reads it directly; opens in a spreadsheet; header lets scripts find columns by name |
| Senses | one big script; separate scripts per metric | one collector loop in Bash | simple to explain; reads `/proc` and `/sys` directly, few extra processes |
| Extra metric (VM has no temperature) | zombie processes; open files; logged-in users; USB devices | zombie processes | normal value is 0, clear OS concept, safe to trigger, easy to read |
| Face / data transfer | read files in the browser; WebSocket; small server with JSON routes polled every 3 s | Python server + polling | `file://` blocks fetch; polling is the simplest; server only reads files |
| Face / design | React or a framework; plain HTML/CSS/JS | plain HTML/CSS/JS | required, and every line can be explained |
| Mood priority | first match wins; last match wins; score | last `if` wins, order scared > feverish > hungry > tired > worried > sleeping > happy | security and hardware danger matter most; idle least; Python-free and easy to change |
| Brain | moving average only; linear trend; machine learning | moving average (now) + least-squares trend, refuses with < 30 rows | explainable in one minute, works with awk, no training data needed |
| Guard Dog | all four checks; only two | all four, all read-only, no root | covers the PDF list; safe on our own machine; high-CPU is information only so stress tests do not look like attacks |
| Alerts | log every sample; log on change | log on change, plus RECOVERY | avoids filling `alerts.log` every 5 seconds |
| Git | everyone on main; branch per part | branch per part + reviewed pull requests | required by the PDF; each member owns a part |
| Docker | build compose now; leave for later | not built in this version | decision taken by the team; **the PDF asks for it**, so we accept the missing marks / will add it later |

## Decisions we changed later (add real ones; Git history will show them)
| Date | What changed | Why |
|---|---|---|
| | | |
