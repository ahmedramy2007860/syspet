# SysPet settings. Every script reads this file.
# "${NAME:-default}" means: use the value from the environment if one is set, otherwise the default.
# That lets tests/run_tests.sh try other thresholds WITHOUT editing this file.
# These are INITIAL ASSUMPTIONS. Replace them with values from your own stress diary (see tests/baseline.sh).

# --- Senses ---
INTERVAL="${INTERVAL:-5}"                        # seconds between measurements
CPU_WARN="${CPU_WARN:-70}"                       # Tired when CPU % >= this
LOAD_WARN="${LOAD_WARN:-2.0}"                    # Tired when 1-minute load average >= this
MEM_WARN="${MEM_WARN:-85}"                       # memory alert when memory % >= this
DISK_FREE_WARN_GB="${DISK_FREE_WARN_GB:-5}"      # Hungry when free disk (GB) <= this
TEMP_WARN="${TEMP_WARN:-80}"                     # Feverish when CPU temperature (C) >= this (only if a sensor exists)
EXTRA_WARN="${EXTRA_WARN:-3}"                    # Feverish when zombie processes >= this (used when there is no temperature)
SLEEP_MINUTES="${SLEEP_MINUTES:-3}"              # Sleeping after this many minutes of low CPU
SLEEP_CPU="${SLEEP_CPU:-5}"                      # "low CPU" means at or below this %
SCARED_SECONDS="${SCARED_SECONDS:-120}"          # Scared lasts this long after the last security event

# --- Brain ---
BRAIN_INTERVAL="${BRAIN_INTERVAL:-30}"           # run the prediction every 30 seconds
BRAIN_WINDOW="${BRAIN_WINDOW:-120}"              # study the newest 120 rows (120 x 5 s = 10 minutes)
BRAIN_MIN_SAMPLES="${BRAIN_MIN_SAMPLES:-30}"     # refuse to predict with fewer rows than this
HORIZON_MINUTES="${HORIZON_MINUTES:-30}"         # how far ahead we predict

# --- Guard dog ---
GUARD_INTERVAL="${GUARD_INTERVAL:-30}"           # run the security checks every 30 seconds
CPU_PROC_WARN="${CPU_PROC_WARN:-80}"             # report a process using >= this % CPU
KNOWN_PROCS="${KNOWN_PROCS:-systemd|sshd|python3|node|bash|code|snapd|Xorg}"   # not "unknown"

# Where all data files live.
DATA_DIR="${DATA_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/data}"
