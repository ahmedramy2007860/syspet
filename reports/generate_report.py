#!/usr/bin/env python3
"""Builds reports/last_hour.html from the REAL data in data/ (last 60 minutes only)."""
import csv, html, json, statistics, time
from collections import Counter
from datetime import datetime
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / "data"
OUT = ROOT / "reports" / "last_hour.html"
cutoff = time.time() - 3600
esc = html.escape


def num(v):
    try:
        return float(v)
    except (TypeError, ValueError):
        return None


# ---- read the last hour of history.csv ----
rows = []
try:
    with (DATA / "history.csv").open(newline="") as f:
        for r in csv.DictReader(f):
            ts = num(r.get("timestamp"))
            if ts is not None and ts >= cutoff:
                rows.append(r)
except FileNotFoundError:
    pass


def values(key):
    return [x for x in (num(r.get(key)) for r in rows) if x is not None]


def avg(key, digits=1, unit="", div=1):
    v = values(key)
    return f"{statistics.mean(v) / div:.{digits}f}{unit}" if v else "N/A"


def peak(key, digits=1, unit="", div=1):
    v = values(key)
    return f"{max(v) / div:.{digits}f}{unit}" if v else "N/A"


def newest(key, digits=0, unit=""):
    v = values(key)
    return f"{v[-1]:.{digits}f}{unit}" if v else "N/A"


def clock(ts):
    return time.strftime("%H:%M:%S", time.localtime(float(ts)))


def read_json(name):
    try:
        return json.loads((DATA / name).read_text())
    except (OSError, ValueError):
        return {}


def recent_lines(name):
    """Lines of a log whose ISO timestamp is inside the last hour."""
    p = DATA / name
    if not p.exists():
        return []
    out = []
    for line in p.read_text(errors="replace").splitlines():
        try:
            t = datetime.fromisoformat(line.split("|", 1)[0].strip()).timestamp()
        except ValueError:
            continue
        if t >= cutoff:
            out.append(line)
    return out


# ---- chart: inline SVG, no libraries ----
def chart():
    W, H = 800, 200
    parts = [f'<svg viewBox="0 0 {W} {H}" class="chart" role="img" aria-label="CPU and memory, last hour">']
    for pct in (0, 50, 100):
        y = H - pct * H / 100
        ty = y + 12 if pct == 100 else y - 4
        parts.append(f'<line x1="0" y1="{y}" x2="{W}" y2="{y}" class="grid"/>'
                     f'<text x="4" y="{ty}" class="axis">{pct}%</text>')
    for key, color in (("cpu_percent", "#b8f36b"), ("memory_percent", "#60a5fa")):
        v = values(key)
        if len(v) >= 2:
            pts = " ".join(f"{i * W / (len(v) - 1):.1f},{H - max(0, min(100, x)) * H / 100:.1f}"
                           for i, x in enumerate(v))
            parts.append(f'<polyline fill="none" stroke="{color}" stroke-width="2" points="{pts}"/>')
    parts.append("</svg>")
    return "".join(parts)


# ---- pieces of the page ----
env = read_json("latest.json").get("environment", "unknown")
pred = read_json("prediction.json")
moods = [r.get("mood") or "unknown" for r in rows]
mood_counts = "".join(
    f"<tr><td>{esc(m)}</td><td>{c}</td><td>{c * 100 / len(moods):.0f}%</td></tr>"
    for m, c in Counter(moods).most_common())
changes, last_mood = [], None
for r in rows:
    m = r.get("mood") or "unknown"
    if m != last_mood:
        changes.append(f"<li>{clock(r['timestamp'])} → <b>{esc(m)}</b></li>")
        last_mood = m

cards = [
    ("Average CPU", avg("cpu_percent", 1, "%")),
    ("Highest CPU", peak("cpu_percent", 1, "%")),
    ("Average memory", avg("memory_percent", 1, "%")),
    ("Disk used now", newest("disk_used_percent", 0, "%")),
    ("Free disk now", newest("disk_free_gb", 0, " GB")),
    ("Average load", avg("load1", 2)),
    ("Highest load", peak("load1", 2)),
    ("Avg network in", avg("net_rx_bps", 1, " KB/s", 1024)),
    ("Avg network out", avg("net_tx_bps", 1, " KB/s", 1024)),
    ("Max zombie processes", peak("extra_metric", 0)),
]
cards_html = "".join(f'<div class="card"><span>{esc(l)}</span><b>{esc(v)}</b></div>' for l, v in cards)

table_rows = "".join(
    f"<tr><td>{clock(r['timestamp'])}</td><td>{esc(r.get('cpu_percent',''))}%</td>"
    f"<td>{esc(r.get('memory_percent',''))}%</td><td>{esc(r.get('disk_used_percent',''))}%</td>"
    f"<td>{esc(r.get('disk_free_gb',''))}</td><td>{esc(r.get('load1',''))}</td>"
    f"<td>{esc(r.get('extra_metric',''))}</td><td>{esc(r.get('mood',''))}</td></tr>"
    for r in rows[-30:])


def log_block(title, lines):
    body = esc("\n".join(lines)) if lines else "Nothing recorded in the last hour."
    return f"<h2>{esc(title)}</h2><pre>{body}</pre>"


if pred:
    pred_html = (f"<p><b>Status:</b> {esc(pred.get('status', '?'))}"
                 f"{' · metric: ' + esc(pred['metric']) if pred.get('metric') else ''}</p>"
                 f"<p>{esc(pred.get('reason', ''))}</p>"
                 f"<small>Prediction made at {clock(pred['timestamp']) if pred.get('timestamp') else '?'}</small>")
else:
    pred_html = "<p>No prediction recorded yet.</p>"

if rows:
    body = f"""
<div class="cards">{cards_html}</div>
<h2>CPU and memory</h2>{chart()}
<p class="legend"><span style="color:#b8f36b">■ CPU</span> &nbsp; <span style="color:#60a5fa">■ Memory</span></p>
<h2>Pet mood history</h2>
<div class="two"><table><tr><th>Mood</th><th>Samples</th><th>Share</th></tr>{mood_counts}</table>
<ul class="changes">{''.join(changes[-15:])}</ul></div>
<h2>Brain prediction</h2>{pred_html}
{log_block("Alerts (last hour)", recent_lines("alerts.log"))}
{log_block("Security events (last hour)", recent_lines("security.log"))}
<h2>Latest 30 measurements</h2>
<table><tr><th>Time</th><th>CPU</th><th>Memory</th><th>Disk used</th><th>Free GB</th><th>Load</th><th>Zombies</th><th>Mood</th></tr>{table_rows}</table>"""
else:
    body = "<p class='warn'>No measurements in the last hour. Start collector/collector.sh and wait a minute.</p>"

CSS = """
body{font:15px/1.5 system-ui,Arial;background:#0f172a;color:#e5ecf6;max-width:1000px;margin:0 auto;padding:32px}
h1,h2{color:#b8f36b} h2{margin-top:32px}
.cards{display:grid;grid-template-columns:repeat(auto-fill,minmax(170px,1fr));gap:12px}
.card{background:#1c2940;border-radius:12px;padding:16px}
.card span{display:block;color:#9ba9bf;font-size:13px} .card b{font-size:24px}
table{width:100%;border-collapse:collapse} td,th{padding:8px 10px;border-bottom:1px solid #39465d;text-align:left}
pre{white-space:pre-wrap;background:#1c2940;padding:14px;border-radius:10px;color:#cbd5e1}
.chart{width:100%;background:#1c2940;border-radius:12px} .grid{stroke:#39465d} .axis{fill:#9ba9bf;font-size:11px}
.two{display:grid;grid-template-columns:1fr 1fr;gap:20px} .changes{margin:0;padding-left:18px}
small,.legend{color:#9ba9bf} .warn{background:#3b2a1a;padding:14px;border-radius:10px}
@media(max-width:700px){.two{grid-template-columns:1fr} body{padding:16px}}
@media print{body{background:#fff;color:#000}.card,pre,.chart{background:#f1f5f9}}
"""

page = f"""<!doctype html><html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>SysPet last-hour report</title><style>{CSS}</style></head><body>
<h1>SysPet · Last hour report</h1>
<small>Generated {time.strftime('%Y-%m-%d %H:%M:%S')} · {len(rows)} measurements · measuring the Ubuntu machine it runs on (virtualization: {esc(str(env))}), not your Mac</small>
{body}
<p><small>All numbers come from data/history.csv, alerts.log, security.log and prediction.json.</small></p>
</body></html>"""

OUT.parent.mkdir(parents=True, exist_ok=True)
OUT.write_text(page)
print(f"Report created: {OUT} ({len(rows)} measurements)")