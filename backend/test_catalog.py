import json
import threading
import unittest
from http.server import ThreadingHTTPServer
from urllib.error import HTTPError
from urllib.request import urlopen

from serve import CatalogHandler


class CatalogContractTest(unittest.TestCase):
    def test_public_catalog_and_unknown_path(self):
        with ThreadingHTTPServer(("127.0.0.1", 0), CatalogHandler) as server:
            worker = threading.Thread(target=server.serve_forever)
            worker.start()
            origin = f"http://127.0.0.1:{server.server_port}"
            try:
                with urlopen(origin + "/v1/listings", timeout=3) as response:
                    self.assertEqual(response.headers.get_content_type(), "application/json")
                    rows = json.load(response)["listings"]
                self.assertEqual([row["id"] for row in rows], ["cafe", "projector"])
                for row in rows:
                    self.assertEqual(set(row), {"id", "name", "commune", "dailyDzd"})
                    self.assertGreater(row["dailyDzd"], 0)
                with self.assertRaises(HTTPError) as unknown:
                    urlopen(origin + "/v1/requests", timeout=3)
                self.assertEqual(unknown.exception.code, 404)
                unknown.exception.close()
            finally:
                server.shutdown()
                worker.join()
