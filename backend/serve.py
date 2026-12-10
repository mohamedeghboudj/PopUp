"""Local contract server for the public Explore catalog. Run with python backend/serve.py."""
import json
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

CATALOG = Path(__file__).with_name("catalog.json")


class CatalogHandler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path != "/v1/listings":
            self.send_error(404)
            return
        payload = CATALOG.read_bytes()
        self.send_response(200)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(payload)))
        self.end_headers()
        self.wfile.write(payload)


if __name__ == "__main__":
    json.loads(CATALOG.read_bytes())
    with ThreadingHTTPServer(("127.0.0.1", 8787), CatalogHandler) as server:
        server.serve_forever()
