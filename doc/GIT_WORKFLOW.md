# Git workflow (one branch per part)

Rules from the PDF: one repo shared with the TA, each member works in their own branch, merge into `main` only through a pull request **reviewed by another member**, at least **15 meaningful commits over at least 3 weeks**. Work committed straight to `main`, or one huge commit at the end, loses the Git marks. Never backdate, squash away or invent history.

## Setup (once)
Person 1 creates an empty repo on GitHub (add the TA and teammates), then in `~/syspet`:
```bash
git init -b main
git add . && git commit -m "Add project structure and first working version"
git branch senses; git branch face; git branch brain; git branch guard-dog
git remote add origin https://github.com/<user>/syspet.git
git push -u origin --all
```
Everyone else: `git clone <repo-url>`. Each person sets their own name once:
`git config user.name "Your Name"` and `git config user.email "you@example.com"`.

## Daily loop (each member, own branch)
```bash
git switch senses            # your branch: senses | face | brain | guard-dog
git pull                     # get teammates' changes
# ...edit one small thing, test it...
git add collector/collector.sh
git commit -m "Validate disk values and fall back to 0"
git push -u origin senses
```
A meaningful commit = one small change that works, with a message that says what and why ("Add load-average rule to Tired mood"), not "update" or "fix".

## Pull request
1. On GitHub: **Compare & pull request**, base `main`, compare `senses`.
2. Write what changed and how you tested it (paste the `./tests/run_tests.sh` result you really saw).
3. A teammate reviews (below), then merges with **Merge pull request** (no force-push).
4. Everyone: `git switch main && git pull`, then `git merge main` into their branch to stay in sync.

## Reviewer checklist
- [ ] I read the diff and can explain every changed line
- [ ] `./tests/run_tests.sh` has no FAIL
- [ ] No passwords, no `data/` files, no screenshots of other people's data
- [ ] Column names / file names / JSON keys unchanged (or changed in every file that uses them)
- [ ] Commit messages are understandable

## Work plan (a PLAN, not history; adapt it to the weeks you have left)
| Week | Senses | Face | Brain | Guard Dog |
|---|---|---|---|---|
| 1 | first stress diary; commit baseline results | make the faces yours (one commit per face you draw) | read `brain.sh`, write the explanation in DESIGN.md | read `check.sh`, test all four checks |
| 2 | set thresholds from your own data | polish report layout; handle missing data | test on your stress data; tune window | add a 5th check or tune KNOWN_PROCS |
| 3 | memory/disk diary entries | bonus: sound or time-of-day | bonus: save `worst day` | bonus: notify-send |
| 4 | final review PRs | README / evidence check | decisions.md | bug stories |
Aim for 2-3 commits per person per week. If fewer than 3 weeks remain before Week 14, tell your TA honestly instead of faking history.
