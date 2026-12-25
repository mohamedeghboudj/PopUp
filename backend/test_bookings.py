import os
import unittest
import uuid
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timedelta, timezone

from google.auth.credentials import AnonymousCredentials
from google.cloud import firestore

from api import create_app
from bookings import BookingService, Problem, days_for, opens, status_at
from catalog import fixture_rows

NOW = datetime(2027, 1, 1, 7, tzinfo=timezone.utc)


def draft():
    return dict(id=uuid.uuid4().hex, listingId="cafe", startDay="2027-01-02",
                endDay="2027-01-03", activity="Workshop", dailyDzd=6000)


class CalendarTests(unittest.TestCase):
    def test_bounded_inclusive_days(self):
        self.assertEqual(len(days_for(draft())), 2)
        for end in ("2027-01-01", "2027-01-16", "2027-02-30", "20270103"):
            with self.assertRaises(Problem):
                days_for(dict(draft(), endDay=end))

    def test_expires_at_the_deadline(self):
        deadline = opens(days_for(draft())[0])
        self.assertEqual(deadline.hour, 8)
        self.assertEqual(status_at(dict(status="pending", expiresAt=deadline), deadline), "expired")


@unittest.skipUnless(os.getenv("FIRESTORE_EMULATOR_HOST") == "127.0.0.1:8080",
                     "Requires the loopback Firestore emulator")
class BookingTests(unittest.TestCase):
    def setUp(self):
        db = firestore.Client(project="demo-popup", credentials=AnonymousCredentials())
        self.addCleanup(db.close)
        self.now = NOW
        self.service = BookingService(db, lambda: self.now)
        self.listing = db.collection("publicListings").document("cafe")
        self.listing.set(dict(fixture_rows()[0], hostUid="owner", arrival="Private entry"))
        for day in days_for(draft()):
            db.collection("reservedDays").document("cafe_" + day.isoformat()).delete()
        for uid, role in [("alice", "renter"), ("bob", "renter"), ("owner", "host"), ("other", "host")]:
            self.service.profile(uid, role)

    def test_http_flow_and_privacy(self):
        def verify(token):
            if token not in ("alice", "bob", "owner", "other"):
                raise Problem("unauthorized", 401)
            return token
        client = create_app(fixture_rows, verify, self.service).test_client()
        def auth(uid):
            return {"Authorization": "Bearer " + uid}
        data = draft()
        route = "/v1/requests"
        one = client.post(route, json=data, headers=auth("alice"))
        self.assertEqual(one.json["request"]["totalDzd"], 13200)
        self.assertNotIn("arrival", one.json["request"])
        self.assertEqual(client.post(route, json=data, headers=auth("alice")).json, one.json)
        self.assertEqual(client.post(route, json=data, headers=auth("bob")).status_code, 403)
        decision = route + "/" + data["id"] + "/decision"
        for who, status in [("other", 403), ("expired", 401), ("owner", 200), ("owner", 200)]:
            result = client.put(decision, json={"status": "accepted"}, headers=auth(who))
            self.assertEqual(result.status_code, status)
            self.assertNotIn(b"Private entry", result.data)
        saved = client.get(route + "?workspace=renter", headers=auth("alice")).json["requests"]
        self.assertEqual(next(x for x in saved if x["id"] == data["id"])["arrival"], "Private entry")
        self.assertNotIn(data["id"], [r["id"] for r in self.service.inbox("bob", "renter")])

    def test_competing_accepts_and_release(self):
        rows = [self.service.submit(uid, draft()) for uid in ("alice", "bob")]
        def decide(row):
            try:
                return self.service.transition("owner", row["id"], "accepted")["status"]
            except Problem as e:
                return e.code
        with ThreadPoolExecutor(max_workers=2) as workers:
            results = list(workers.map(decide, rows))
        self.assertCountEqual(results, ["accepted", "dates_unavailable"])
        i = results.index("accepted")
        self.service.transition(("alice", "bob")[i], rows[i]["id"], "cancelled")
        self.assertEqual(decide(rows[1-i]), "accepted")

    def test_expiry_and_price(self):
        row = self.service.submit("alice", draft())
        self.listing.update({"dailyDzd": 6500})
        with self.assertRaisesRegex(Problem, "price_changed"):
            self.service.transition("owner", row["id"], "accepted")
        self.now += timedelta(hours=24)
        with self.assertRaisesRegex(Problem, "expired"):
            self.service.transition("owner", row["id"], "declined")

    def test_roles_do_not_grant_ownership_or_allow_forged_submission(self):
        data = draft()
        for key in ("uid", "renterUid", "hostUid", "totalDzd", "status", "arrival"):
            with self.assertRaisesRegex(Problem, "invalid"):
                self.service.submit("alice", dict(data, **{key: "other"}))
        self.service.profile("owner", "renter")
        with self.assertRaisesRegex(Problem, "forbidden"):
            self.service.submit("owner", data)
        with self.assertRaisesRegex(Problem, "forbidden"):
            self.service.inbox("alice", "host")
        self.service.submit("alice", data)
        self.assertEqual(self.service.inbox("other", "host"), [])
        self.service.profile("alice", "host")
        with self.assertRaisesRegex(Problem, "forbidden"):
            self.service.transition("alice", data["id"], "accepted")
        with self.assertRaisesRegex(Problem, "forbidden"):
            self.service.transition("bob", data["id"], "cancelled")
        with self.assertRaisesRegex(Problem, "id_conflict"):
            self.service.submit("alice", dict(data, activity="Changed"))

    def test_cancellation_retry_hides_arrival_and_preserves_new_booking(self):
        data = draft()
        key = data["id"]
        self.service.submit("alice", data)
        self.service.transition("owner", key, "accepted")
        cancelled = self.service.transition("alice", key, "cancelled")
        self.assertNotIn("arrival", cancelled)
        replacement = self.service.submit("bob", draft())
        self.service.transition("owner", replacement["id"], "accepted")
        self.assertEqual(self.service.transition("alice", key, "cancelled"), cancelled)
        self.assertEqual(self.service.submit("alice", data), cancelled)
        saved = next(r for r in self.service.inbox("alice", "renter") if r["id"] == key)
        self.assertNotIn("arrival", saved)
        with self.assertRaisesRegex(Problem, "dates_unavailable"):
            self.service.submit("alice", draft())
