#!/usr/bin/env python3
"""Mini web site of the Pi (port 80), python standard library only.

  /                 dashboard (temp-fire.html)
  /vendor/...       static files (uPlot)
  GET  /api/fan     fan state: {"state": "on"|"off", "mode": "auto"|"on"|"off"}
  POST /api/fan     force the fan: {"mode": "auto"|"on"|"off"}
  /netdata/...      proxy to the local Netdata (graphs), read only

The fan is driven by do_temp.pl only (same logic as push_temps.sh).
Settings (environment, /etc/default/pi-zeroconf): WEB_PORT, WEB_ROOT, NETDATA_URL, DO_TEMP.
"""

import json
import os
import subprocess
import sys
import urllib.error
import urllib.request
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer

PORT = int(os.environ.get("WEB_PORT", "80"))
ROOT = os.environ.get("WEB_ROOT", "/usr/local/share/pi-zeroconf/web")
NETDATA = os.environ.get("NETDATA_URL", "http://127.0.0.1:19999").rstrip("/")
DO_TEMP = os.environ.get("DO_TEMP", "/usr/local/bin/do_temp.pl")
INDEX = "/temp-fire.html"
MODES = ("auto", "on", "off")


def do_temp(*args):
    out = subprocess.run([DO_TEMP, *args], stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                         universal_newlines=True, timeout=10)
    if out.returncode != 0:
        raise RuntimeError(out.stderr.strip() or "do_temp.pl failed")
    return out.stdout


def fan_status():
    return json.loads(do_temp("status"))


class Handler(SimpleHTTPRequestHandler):
    server_version = "pi-zeroconf-web"

    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=ROOT, **kwargs)

    def log_message(self, fmt, *args):
        # API and page loads only: the dashboard polls Netdata every 10 s
        if not self.path.startswith("/netdata/"):
            sys.stderr.write("%s %s\n" % (self.address_string(), fmt % args))

    def send_json(self, code, data):
        body = json.dumps(data).encode()
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        if self.path == "/api/fan":
            try:
                self.send_json(200, fan_status())
            except Exception as e:
                self.send_json(500, {"error": str(e)})
        elif self.path.startswith("/netdata/"):
            self.proxy_netdata()
        else:
            if self.path in ("/", "/index.html") or self.path.startswith("/#"):
                self.path = INDEX
            super().do_GET()

    def do_POST(self):
        if self.path != "/api/fan":
            self.send_json(404, {"error": "not found"})
            return
        try:
            length = int(self.headers.get("Content-Length") or 0)
            mode = json.loads(self.rfile.read(length) or b"{}").get("mode")
        except ValueError:
            mode = None
        if mode not in MODES:
            self.send_json(400, {"error": "mode must be one of: " + ", ".join(MODES)})
            return
        try:
            do_temp("mode", mode)
            sys.stderr.write("%s fan mode set to %s\n" % (self.address_string(), mode))
            self.send_json(200, fan_status())
        except Exception as e:
            self.send_json(500, {"error": str(e)})

    def proxy_netdata(self):
        path = self.path[len("/netdata"):]
        if not path.startswith("/api/"):
            self.send_json(403, {"error": "only the Netdata API is proxied"})
            return
        try:
            with urllib.request.urlopen(NETDATA + path, timeout=15) as r:
                body, code, ctype = r.read(), r.status, r.headers.get("Content-Type", "application/json")
        except urllib.error.HTTPError as e:
            body, code, ctype = e.read(), e.code, e.headers.get("Content-Type", "text/plain")
        except Exception as e:
            self.send_json(502, {"error": "netdata unreachable: %s" % e})
            return
        self.send_response(code)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body)


if __name__ == "__main__":
    ThreadingHTTPServer.daemon_threads = True
    httpd = ThreadingHTTPServer(("", PORT), Handler)
    sys.stderr.write("pi-zeroconf-web listening on port %d (root %s)\n" % (PORT, ROOT))
    httpd.serve_forever()
