"""Shared booking boundary. The server owns prices, identities and calendar days."""
import re
from datetime import date, datetime, time, timedelta, timezone
from zoneinfo import ZoneInfo

from google.cloud import firestore
from google.cloud.firestore_v1.base_query import FieldFilter

from catalog import IDS, public_row

ALGIERS = ZoneInfo("Africa/Algiers")
FIELDS = {"id", "listingId", "startDay", "endDay", "activity", "dailyDzd"}


class Problem(Exception):
    def __init__(self, code, status):
        super().__init__(code)
        self.code, self.status = code, status


def require(test):
    if not test:
        raise Problem("invalid", 400)


def allowed(test):
    if not test:
        raise Problem("forbidden", 403)


def valid_id(key):
    require(isinstance(key, str) and re.fullmatch("[a-f0-9]{32}", key))


def days_for(data):
    try:
        start, end = (date.fromisoformat(data[k]) for k in ("startDay", "endDay"))
    except (TypeError, ValueError):
        raise Problem("invalid", 400) from None
    require(start.isoformat() == data["startDay"] and end.isoformat() == data["endDay"])
    count = (end - start).days + 1
    require(1 <= count <= 14)
    return [start + timedelta(days=i) for i in range(count)]


def opens(day):
    return datetime.combine(day, time(9), ALGIERS).astimezone(timezone.utc)


def status_at(row, now):
    if row["status"] == "pending" and now >= row["expiresAt"]:
        return "expired"
    return row["status"]


def public_booking(row, uid, now):
    result = {k: row[k] for k in FIELDS | {"name", "commune", "feeDzd", "totalDzd"}}
    result["status"] = status_at(row, now)
    result["expiresAt"] = row["expiresAt"].astimezone(timezone.utc).isoformat()
    if result["status"] == "accepted" and uid == row["renterUid"]:
        result["arrival"] = row["arrival"]
    return result


def utc_now():
    return datetime.now(timezone.utc)


class BookingService:
    def __init__(self, db, clock=utc_now):
        self.db, self.clock = db, clock
        self.users = db.collection("users")
        self.listings = db.collection("publicListings")
        self.requests = db.collection("rentalRequests")
        self.days = db.collection("reservedDays")

    def profile(self, uid, role=None):
        ref = self.users.document(uid)
        if role is not None:
            require(role in ("renter", "host"))
            ref.set({"roles": firestore.ArrayUnion([role])}, merge=True)
        roles = (ref.get().to_dict() or {}).get("roles", [])
        owned = []
        if "host" in roles:
            for key in IDS:
                listing = self.listings.document(key).get().to_dict() or {}
                if listing.get("hostUid") == uid:
                    owned.append(key)
        return dict(uid=uid, roles=[r for r in ("renter", "host") if r in roles],
                    ownedListingIds=owned)

    def _authorize(self, uid, role, tx=None):
        user = self.users.document(uid).get(transaction=tx).to_dict() or {}
        allowed(role in user.get("roles", []))

    def inbox(self, uid, role):
        require(role in ("renter", "host"))
        self._authorize(uid, role)
        query = self.requests.where(filter=FieldFilter(role + "Uid", "==", uid))
        rows = [doc.to_dict() for doc in query.limit(100).stream()]
        now = self.clock()
        rows.sort(key=lambda row: row["createdAt"], reverse=True)
        return [public_booking(row, uid, now) for row in rows]

    def _listing(self, tx, key):
        data = self.listings.document(key).get(transaction=tx).to_dict() or {}
        if not data.get("hostUid") or not data.get("arrival"):
            raise Problem("unavailable", 503)
        return data, public_row(key, data)

    def _slots(self, tx, row):
        docs = []
        for day in days_for(row):
            ref = self.days.document(row["listingId"] + "_" + day.isoformat())
            docs.append((ref, ref.get(transaction=tx).to_dict()))
        return docs

    def submit(self, uid, data):
        require(isinstance(data, dict) and set(data) == FIELDS)
        valid_id(data["id"])
        require(data["listingId"] in IDS)
        require(type(data["dailyDzd"]) is int and data["dailyDzd"] > 0)
        require(isinstance(data["activity"], str) and 1 <= len(data["activity"].strip()) <= 280)
        data = dict(data, activity=data["activity"].strip())
        days = days_for(data)
        ref = self.requests.document(data["id"])

        @firestore.transactional
        def create(tx):
            self._authorize(uid, "renter", tx)
            old = ref.get(transaction=tx).to_dict()
            if old:
                allowed(old["renterUid"] == uid)
                if any(old[k] != data[k] for k in FIELDS):
                    raise Problem("id_conflict", 409)
                return old
            listing, terms = self._listing(tx, data["listingId"])
            allowed(listing["hostUid"] != uid)
            if terms["dailyDzd"] != data["dailyDzd"]:
                raise Problem("price_changed", 409)
            if any(value for _, value in self._slots(tx, data)):
                raise Problem("dates_unavailable", 409)
            now = self.clock()
            require(opens(days[0]) > now)
            subtotal = terms["dailyDzd"] * len(days)
            fee = (subtotal + 5) // 10
            row = dict(data, renterUid=uid, hostUid=listing["hostUid"], status="pending",
                       name=terms["name"], commune=terms["commune"], feeDzd=fee,
                       totalDzd=subtotal + fee, createdAt=now, arrival=listing["arrival"],
                       expiresAt=min(now + timedelta(hours=24), opens(days[0])))
            tx.create(ref, row)
            return row

        return public_booking(create(self.db.transaction()), uid, self.clock())

    def transition(self, uid, key, target):
        valid_id(key)
        require(target in ("accepted", "declined", "cancelled"))
        role = "renter" if target == "cancelled" else "host"
        ref = self.requests.document(key)

        @firestore.transactional
        def change(tx):
            self._authorize(uid, role, tx)
            row = ref.get(transaction=tx).to_dict()
            allowed(row and row[role + "Uid"] == uid)
            if role == "host":
                listing, terms = self._listing(tx, row["listingId"])
                allowed(listing["hostUid"] == uid)
            if row["status"] == target:
                return row
            release = row["status"] == "accepted" and target == "cancelled"
            if not release and row["status"] != "pending":
                raise Problem("conflict", 409)
            slots = self._slots(tx, row) if release or target == "accepted" else []
            now = self.clock()
            if status_at(row, now) == "expired":
                raise Problem("expired", 409)
            if release and opens(days_for(row)[0]) <= now:
                raise Problem("conflict", 409)
            if target == "accepted":
                if terms["dailyDzd"] != row["dailyDzd"]:
                    raise Problem("price_changed", 409)
                if any(value for _, value in slots):
                    raise Problem("dates_unavailable", 409)
                for slot, _ in slots:
                    tx.create(slot, {"requestId": key})
            elif release:
                for slot, value in slots:
                    if value and value.get("requestId") == key:
                        tx.delete(slot)
            tx.update(ref, {"status": target, "updatedAt": now})
            return dict(row, status=target)

        return public_booking(change(self.db.transaction()), uid, self.clock())
