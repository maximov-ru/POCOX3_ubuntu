#!/usr/bin/env python3
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from datetime import datetime, timezone
from pathlib import Path

HOST = "127.0.0.1"
PORT = 8765
STATUS_FILE = Path.home() / "status_text"
LOG_FILE = Path.home() / ".local/share/pocox3-status-server/access.log"
FALLBACK = "POCO X3 server\n"


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path not in ("/", "/status"):
            self.send_error(404)
            return

        try:
            text = STATUS_FILE.read_text(encoding="utf-8")
        except OSError:
            text = FALLBACK

        text = text.strip() or FALLBACK.strip()
        body = (text + "\n").encode("utf-8")
        LOG_FILE.parent.mkdir(parents=True, exist_ok=True)
        with LOG_FILE.open("a", encoding="utf-8") as log:
            now = datetime.now(timezone.utc).isoformat()
            log.write(f"{now} {self.client_address[0]} {self.path} {text!r}\n")

        self.send_response(200)
        self.send_header("Content-Type", "text/plain; charset=utf-8")
        self.send_header("Cache-Control", "no-store")
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, fmt, *args):
        return


if __name__ == "__main__":
    server = ThreadingHTTPServer((HOST, PORT), Handler)
    server.serve_forever()
