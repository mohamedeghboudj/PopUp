import unittest
from unittest.mock import Mock

from api import create_app
from catalog import fixture_rows
from bookings import Problem


class ApiTests(unittest.TestCase):
    def setUp(self):
        self.service = Mock()
        self.verify = Mock(return_value="verified")
        self.client = create_app(fixture_rows, self.verify, self.service).test_client()
        self.headers = {"Authorization": "Bearer local-test"}

    def test_public_and_private_boundary(self):
        self.assertEqual(self.client.get("/health").json, {"ok": True})
        self.assertEqual(self.client.get("/v1/listings").json["listings"], fixture_rows())
        for path in ["/v1/me", "/v1/requests?workspace=host"]:
            self.assertEqual(self.client.get(path).status_code, 401)
        self.verify.assert_not_called()
        self.verify.side_effect = Problem("unauthorized", 401)
        self.assertEqual(self.client.get("/v1/me", headers=self.headers).status_code, 401)
        self.service.profile.assert_not_called()

    def test_identity_and_allowed_roles(self):
        self.service.profile.return_value = dict(uid="verified", roles=[], ownedListingIds=[])
        result = self.client.get("/v1/me?uid=forged", headers=self.headers)
        self.assertEqual(result.json["uid"], "verified")
        self.service.profile.assert_called_once_with("verified")
        self.assertEqual(self.client.put("/v1/me/roles/admin", headers=self.headers).status_code, 400)
        self.assertEqual(self.client.get("/v1/requests", headers=self.headers).status_code, 400)

    def test_no_secret_in_error(self):
        self.service.profile.side_effect = RuntimeError("secret")
        result = self.client.get("/v1/me", headers=self.headers)
        self.assertEqual(result.status_code, 503)
        self.assertNotIn(b"secret", result.data)
        self.assertEqual(result.headers["Cache-Control"], "no-store")

    def test_mutation_contract(self):
        key = "a" * 32
        self.service.transition.return_value = {"id": key, "status": "accepted"}
        route = "/v1/requests/" + key + "/decision"
        bad = self.client.put(route, headers=self.headers, json=dict(status="accepted", uid="host"))
        self.assertEqual(bad.status_code, 400)
        ok = self.client.put(route, headers=self.headers, json=dict(status="accepted"))
        self.assertEqual(ok.json["request"]["status"], "accepted")
        self.service.transition.assert_called_once_with("verified", key, "accepted")
