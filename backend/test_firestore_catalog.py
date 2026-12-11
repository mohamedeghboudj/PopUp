import json
import threading
import unittest
from functools import partial
from http.server import ThreadingHTTPServer
from unittest.mock import Mock
from urllib.error import HTTPError
from urllib.request import urlopen

from catalog import firestore_rows, public_row
from serve import CatalogHandler


class CatalogSourceTests(unittest.TestCase):
    def test_projects_only_public_fields_and_orders_by_id(self):
        db = Mock()
        refs = db.collection.return_value
        refs.document.side_effect = lambda key: key
        cafe = Mock(id="cafe", exists=True)
        cafe.to_dict.return_value = dict(name=" Café ", commune="Hydra", dailyDzd=6500, owner="private")
        projector = Mock(id="projector", exists=False)
        db.get_all.return_value = [projector, cafe]
        self.assertEqual(firestore_rows(db), [dict(id="cafe", name="Café", commune="Hydra", dailyDzd=6500)])
        db.get_all.assert_called_once_with(["cafe", "projector"], retry=None, timeout=10)
        db.get_all.return_value = []
        self.assertEqual(firestore_rows(db), [])

    def test_invalid_rates_and_empty_names(self):
        for rate in [0, -1, 2.5, True]:
            with self.assertRaises(ValueError):
                public_row("cafe", dict(name="Test", commune="Hydra", dailyDzd=rate))
        with self.assertRaises(ValueError):
            public_row("cafe", dict(name=" ", commune="Hydra", dailyDzd=5))

    def test_upstream_failure_is_503_without_leaking_details(self):
        reader = Mock(side_effect=RuntimeError("private detail"))
        handler = partial(CatalogHandler, read_rows=reader)
        with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
            worker = threading.Thread(target=server.serve_forever)
            worker.start()
            try:
                with self.assertRaises(HTTPError) as caught:
                    urlopen(f"http://127.0.0.1:{server.server_port}/v1/listings", timeout=3)
                with caught.exception as response:
                    self.assertEqual(response.code, 503)
                    self.assertEqual(json.load(response), {"error": "catalog_unavailable"})
            finally:
                server.shutdown()
                worker.join()
