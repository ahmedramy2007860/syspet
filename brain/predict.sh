#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
HISTORY="$ROOT/data/history.csv"
OUT="$ROOT/data/prediction.json"
mkdir -p "$ROOT/data"
if [[ ! -f "$HISTORY" ]] || [[ $(wc -l < "$HISTORY") -lt 7 ]]; then
  printf '{"timestamp":%s,"status":"insufficient_data","prediction":"unknown","reason":"Need at least 6 measurements."}\n' "$(date +%s)" > "$OUT"
  echo "Not enough history yet (need at least 6 measurements)."
  exit 0
fi
# Compare the average of the latest three samples with the previous three.
result=$(awk -F, 'NR>1 {cpu[++n]=$2; mem[n]=$3; disk[n]=$4} END {
 if(n<6){print "unknown|Not enough data"; exit}
 oldc=(cpu[n-5]+cpu[n-4]+cpu[n-3])/3; newc=(cpu[n-2]+cpu[n-1]+cpu[n])/3;
 oldm=(mem[n-5]+mem[n-4]+mem[n-3])/3; newm=(mem[n-2]+mem[n-1]+mem[n])/3;
 oldd=(disk[n-5]+disk[n-4]+disk[n-3])/3; newd=(disk[n-2]+disk[n-1]+disk[n])/3;
 if(newc-oldc>15) print "worried|CPU average rose by more than 15 percentage points";
 else if(newm-oldm>15) print "worried|Memory average rose by more than 15 percentage points";
 else if(newd-oldd>5) print "worried|Disk usage is increasing quickly";
 else print "stable|Recent averages are not rising sharply";
}')
status="${result%%|*}"; reason="${result#*|}"
python3 - "$OUT" "$status" "$reason" <<'PY'
import json,sys,time
path,status,reason=sys.argv[1:]
obj={"timestamp":int(time.time()),"status":status,"prediction":"possible_trouble_within_30_minutes" if status=="worried" else ("stable" if status=="stable" else "unknown"),"reason":reason,"horizon_minutes":30}
with open(path,"w") as f: json.dump(obj,f)
PY
cat "$OUT"
