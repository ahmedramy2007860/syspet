# AI use log

The PDF allows AI tools for learning if each use is recorded: **what we asked, what we kept, what we changed**.
Anything we cannot explain in the discussion gets zero, whoever wrote it. Be honest: do not write that we wrote code that an AI wrote.
The first columns below are prefilled from our real chat history. **The last three columns must be filled in by us.**

Tool: Claude (Anthropic), via the claude.ai chat. Dates are when the chat happened (the chat history is the proof).

| # | Date | What we asked | What the AI gave | What we kept | What we changed ourselves | What we learned / can explain |
|---|---|---|---|---|---|---|
| 1 | 2026-12-19 | Read the project PDF, make a requirements checklist, explain the architecture | checklist, architecture, proposed choices (CSV log, zombie metric, mood priority, creature idea) | | | |
| 2 | 2026-12-19 | Compare our screenshots with the PDF and say what is missing | list of bugs (N/A disk, 0 network, hard-coded values) and a to-do list | | | |
| 3 | 2026-12-19 | Fix schema mismatches between collector, brain, guard dog, server, app.js and the report | new `collector.sh`, `brain.sh`, `check.sh`, `guard.sh`, `server.py`, `app.js`, `generate_report.py`, `settings.sh`, `start.sh`, `stop.sh` | | | |
| 4 | 2026-12-19 | Write `index.html` and `style.css` for the dashboard | both files | | | |
| 5 | 2026-12-19 | Complete the missing parts (docs, evidence templates, Git workflow, tests) | `tests/*.sh`, README, DESIGN, decisions, bug-story and stress-diary templates, cheat sheet | | | |

## Rules we follow
- We re-typed or edited parts ourselves and can explain every line in the files we own.
- AI output was run and checked on our own VM. We only claim a test passed if we saw it pass.
- Screenshots, stress-diary results and bug stories come from our own runs.
- Add a new row for every new use, also for small questions.

## Things the AI got wrong or we had to fix (honest notes)
- ______________________________
