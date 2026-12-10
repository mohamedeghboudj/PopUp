"""Serve the two public listings on the USB demo's loopback endpoint."""
import argparse
import json
import logging
from functools import partial
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

from catalog import fixture_rows, firestore_client, firestore_rows


class CatalogHandler(BaseHTTPRequestHandler):
    def __init__(self, *args, read_rows=fixture_rows, **kwargs):
        self.read_rows = read_rows
        super().__init__(*args, **kwargs)

    def do_GET(self):
        if self.path != "/v1/listings":
            self.send_error(404)
            return
        try:
            result = {"listings": self.read_rows()}
            status = 200
        except Exception as error:
            logging.warning("Catalogue read failed (%s)", type(error).__name__)
            result = {"error": "catalog_unavailable"}
            status = 503
        payload = json.dumps(result, ensure_ascii=False).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Cache-Control", "no-store")
        self.send_header("Content-Length", str(len(payload)))
        self.end_headers()
        self.wfile.write(payload)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--firestore-project", help="Read from this project using server credentials")
    options = parser.parse_args()
    read = fixture_rows
    if options.firestore_project:
        read = partial(firestore_rows, firestore_client(options.firestore_project))
    with ThreadingHTTPServer(("127.0.0.1", 8787), partial(CatalogHandler, read_rows=read)) as server:
        server.serve_forever()
