#!/usr/bin/env python3
"""SysPet web server. Serves web/ and a few small JSON routes (/api/...).
It only READS the files in data/ that the other parts write. It invents nothing."""
import csv, json, subprocess, sys, time
from collections import deque
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

ROOT = Path(__file__).resolve().parent
WEB, DATA = ROOT / "web", ROOT / "data"
REPORT = ROOT / "reports" / "last_hour.html"
PORT = 8080
STALE_AFTER = 30          # seconds: older than this and the collector is considered stopped


def read_json(name):
    try:
        return json.loads((DATA / name).read_text())
    except (OSError, ValueError):
        return None


def read_lines(name, limit=5):
    try:
        lines = (DATA / name).read_text(errors="replace").splitlines()
    except OSError:
        return []
    return [l.strip() for l in lines if l.strip()][-limit:]


def to_number(v):
    try:
        return float(v)
    except (TypeError, ValueError):
        return None           # "NA" or empty becomes null in the JSON


def read_history(limit=20):
    p = DATA / "history.csv"
    if not p.exists():
        return []
    rows = deque(maxlen=limit)
    with p.open(newline="", errors="replace") as f:
        for row in csv.DictReader(f):
            if to_number(row.get("timestamp")) is None:
                continue      # skip broken lines
            item = {k: to_number(v) for k, v in row.items() if k and k != "mood"}
            item["mood"] = row.get("mood") or ""
            rows.append(item)
    return list(rows)


class Handler(SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=str(WEB), **kwargs)

    def send_json(self, payload, status=200):
        body = json.dumps(payload).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Cache-Control", "no-store")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def send_report(self):
        # Rebuild the report every time the page is opened, so it is always fresh.
        try:
            subprocess.run([sys.executable, str(ROOT / "reports" / "generate_report.py")],
                           timeout=20, capture_output=True)
        except Exception:
            pass
        if not REPORT.exists():
            self.send_error(404, "Report not generated yet")
            return
        body = REPORT.read_bytes()
        self.send_response(200)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        path = self.path.split("?", 1)[0]
        if path == "/api/latest":
            d = read_json("latest.json")
            if d is None:
                self.send_json({"error": "no_data",
                                "message": "No data yet. Start collector/collector.sh."})
            else:
                age = time.time() - float(d.get("timestamp", 0))
                d["age_seconds"] = round(age, 1)
                d["stale"] = age > STALE_AFTER
                self.send_json(d)
        elif path == "/api/history":
            self.send_json(read_history(20))
        elif path == "/api/prediction":
            self.send_json(read_json("prediction.json") or
                           {"status": "no_data", "reason": "The brain has not run yet. Start brain/brain.sh."})
        elif path == "/api/alerts":
            self.send_json(read_lines("alerts.log", 5))
        elif path == "/api/security":
            self.send_json(read_lines("security.log", 5))
        elif path.startswith("/api/"):
            self.send_json({"error": "not_found"}, 404)
        elif path == "/report":
            self.send_report()
        else:
            super().do_GET()

    def log_message(self, *args):
        pass


if __name__ == "__main__":
    print(f"SysPet server running on http://0.0.0.0:{PORT}", flush=True)
    ThreadingHTTPServer(("0.0.0.0", PORT), Handler).serve_forever()