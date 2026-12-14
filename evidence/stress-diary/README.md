# Stress diary

**Every member** does at least 3 experiments on **their own** machine (our VM): CPU, disk, memory.
Copy `_TEMPLATE.md` to `<yourname>-cpu.md`, `<yourname>-disk.md`, `<yourname>-memory.md` and fill it in.
Put screenshots in `screenshots/` named like `yourname-cpu-tired.png`.

## What you must collect yourself (nothing here can be pre-filled)
1. The exact commands you ran.
2. Start and end times (`date`).
3. A screenshot of the pet changing mood. **Username and hostname must be visible** (terminal prompt `user@host`) next to the web page.
4. The matching lines from `data/history.csv` (and `alerts.log` / `security.log`).
5. The mood before and after, in your own words.

## Easiest way
```bash
./start.sh                       # in one terminal; website open next to a second terminal
./tests/baseline.sh              # idle numbers BEFORE the test (copy them into the diary)
./tests/demo.sh tired            # CPU experiment  (PDF: yes > /dev/null & for 2 minutes, then kill it)
./tests/demo.sh hungry           # disk experiment (PDF: fallocate -l 1G big.tmp, then delete it)
./tests/demo.sh memory           # memory experiment
```
`demo.sh` prints the history lines at the end. Copy them into your diary file.
It uses safe, short versions of the PDF commands. If you prefer the PDF's own commands:
- CPU: `yes > /dev/null &` ... wait 2 minutes ... `kill %1` (or `pkill yes`)
- Disk: `fallocate -l 1G big.tmp` ... `rm big.tmp` (a 1 GB file may not be enough to cross our disk threshold, say so honestly if the pet does not change)
- Memory: open many programs or run `./tests/demo.sh memory`

## After the three experiments
Run `./tests/baseline.sh` again with all your history and **choose your final thresholds** from your numbers.
Write the final values in `DESIGN.md` section 4 (for example: "our CPU idles at 2 %, stress peaks at 100 %, so tired starts at 70 %").
Then run the brain on this data and describe what it predicted and whether it was right.
An experiment where the pet did **not** change is still valid evidence. Describe it honestly.
