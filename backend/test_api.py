import unittest
from unittest.mock import Mock, patch

from firebase_admin import auth

from api import create_app, verify_google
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

    @patch("firebase_admin.auth.verify_id_token")
    def test_only_verified_google_identity_reaches_profile(self, verify):
        client = create_app(fixture_rows, verify_google, self.service).test_client()
        for error in [auth.InvalidIdTokenError("invalid"),
                      auth.ExpiredIdTokenError("expired", ValueError())]:
            verify.side_effect = error
            response = client.get("/v1/me", headers=self.headers)
            self.assertEqual(response.status_code, 401)
            self.assertEqual(response.json, {"error": "unauthorized"})
        verify.side_effect = None
        for claims in [{}, {"uid": "other"}, {"uid": "x", "firebase": {"sign_in_provider": "password"}},
                       {"uid": "", "firebase": {"sign_in_provider": "google.com"}}]:
            verify.return_value = claims
            self.assertEqual(client.get("/v1/me", headers=self.headers).status_code, 401)
        self.service.profile.assert_not_called()
        verify.return_value = {"uid": "real-user", "firebase": {"sign_in_provider": "google.com"}}
        self.service.profile.return_value = {"uid": "real-user", "roles": [], "ownedListingIds": []}
        result = client.get("/v1/me?uid=other", headers=self.headers)
        self.assertEqual(result.status_code, 200)
        self.service.profile.assert_called_once_with("real-user")
        verify.assert_called_with("local-test")

    def test_every_private_route_requires_a_bearer_token(self):
        for method, url in [("GET", "/v1/me"), ("PUT", "/v1/me/roles/host"),
                            ("GET", "/v1/requests?workspace=renter"), ("POST", "/v1/requests"),
                            ("PUT", "/v1/requests/key/decision"), ("PUT", "/v1/requests/key/cancel")]:
            for value in ("", "Bearer", "Basic example", "Bearer a b"):
                response = self.client.open(url, method=method, headers={"Authorization": value})
                self.assertEqual(response.status_code, 401)
        self.verify.assert_not_called()
        self.assertEqual(self.service.mock_calls, [])
