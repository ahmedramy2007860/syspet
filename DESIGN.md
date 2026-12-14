# SysPet Design

## Character
Working concept: an original Egyptian-inspired digital guardian. The team must finalize its unique name, sketch, and original expressions with the TA before registration. Do not copy an existing actor or TV character.

## Log format
CSV with header:
`timestamp,cpu_percent,memory_percent,disk_used_percent,disk_free_gb,load1,network_rx_bytes,network_tx_bytes,extra_metric,extra_label`

Timestamp is Unix epoch seconds. Percentages are numeric. Network fields are bytes per second. The extra metric is the count of runnable processes, useful in a VM where temperature may be unavailable.

## Initial thresholds
- CPU warning: 70%
- Memory warning: 85%
- Free disk warning: 5 GB
- Temperature warning: 80 C when exposed
These are starter values, not measured facts. Calibrate using each member's stress diary and document the final team choice.

## Moods
Happy: no warning.
Tired: CPU reaches CPU_WARN.
Hungry: free disk reaches DISK_FREE_WARN_GB.
Feverish: temperature reaches TEMP_WARN when available.
Scared: Guard Dog records a recent security event.
Worried: Brain predicts a rising metric trend; the collector reads `prediction.json` and selects Worried when its status is `worried`.
Sleeping: CPU below 5% for three consecutive samples and no warning.

Suggested priority: Scared > Feverish > Hungry > Tired > Worried > Sleeping > Happy. If VM temperature is unavailable, choose and justify an extra metric threshold with the TA; do not label it as CPU temperature.

## Brain
Compare mean of the previous three samples against mean of the latest three. A rise of more than 15 percentage points in CPU or memory, or more than 5 points in disk usage, marks a warning trend. This is intentionally explainable and should be calibrated against recorded history. It does not guarantee a 30-minute forecast.

## Guard Dog
Read-only checks: new listening sockets compared with a saved baseline; failed login messages from journal when readable; processes consuming at least 80% CPU; SHA-256 comparison of project scripts/config against a baseline. Findings are signals to investigate, not proof of compromise.

## Report
Last-hour table of recorded CPU, memory, disk, and load samples plus alert/security log excerpts. A real chart can be added after team review; the table is the initial visual summary.

## Architecture
Bash collector -> CSV history + latest JSON + alerts log.
Bash/AWK Brain -> prediction JSON.
Bash Guard Dog -> security log and recent-event flag.
Python standard-library HTTP server -> static website and read-only JSON endpoints.
Browser JavaScript -> pet, metrics, predictions, recent events.
Python report generator -> standalone last-hour HTML report.

Docker is intentionally outside this implementation.
