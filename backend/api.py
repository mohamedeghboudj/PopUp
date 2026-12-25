"""PopUp HTTPS service. Production uses Firebase and the default Firestore DB."""
import os
from functools import cache, wraps

from flask import Flask, request
from werkzeug.exceptions import HTTPException

from bookings import BookingService, Problem, require
from catalog import firestore_client, firestore_rows

PROJECT = "popup-ensia-rentals"


def verify_google(token):
    from firebase_admin import auth

    try:
        claims = auth.verify_id_token(token)
    except (auth.InvalidIdTokenError, ValueError):
        raise Problem("unauthorized", 401) from None
    uid = claims.get("uid")
    provider = claims.get("firebase", {}).get("sign_in_provider")
    if provider != "google.com" or not isinstance(uid, str) or not uid or "/" in uid:
        raise Problem("unauthorized", 401)
    return uid


def create_app(read_rows, verify, bookings):
    app = Flask(__name__)
    app.config["MAX_CONTENT_LENGTH"] = 8192

    def protected(handler):
        @wraps(handler)
        def wrapped(*args, **kwargs):
            parts = request.headers.get("Authorization", "").split()
            if len(parts) != 2 or parts[0].lower() != "bearer":
                raise Problem("unauthorized", 401)
            return handler(verify(parts[1]), *args, **kwargs)
        return wrapped

    @app.after_request
    def no_cache(response):
        response.headers["Cache-Control"] = "no-store"
        return response

    @app.errorhandler(Exception)
    def error(err):
        if isinstance(err, Problem):
            return {"error": err.code}, err.status
        if isinstance(err, HTTPException):
            return {"error": "invalid"}, err.code
        app.logger.warning("Service failure (%s)", type(err).__name__)
        return {"error": "catalog_unavailable" if request.path == "/v1/listings" else "unavailable"}, 503

    @app.get("/health")
    def health():
        return {"ok": True}

    @app.get("/v1/listings")
    def catalog():
        return {"listings": read_rows()}

    @app.get("/v1/me")
    @protected
    def me(uid):
        return bookings.profile(uid)

    @app.put("/v1/me/roles/<role>")
    @protected
    def grant(uid, role):
        require(role in ("renter", "host"))
        return bookings.profile(uid, role)

    @app.get("/v1/requests")
    @protected
    def inbox(uid):
        role = request.args.get("workspace")
        require(role in ("renter", "host"))
        return {"requests": bookings.inbox(uid, role)}

    @app.post("/v1/requests")
    @protected
    def submit(uid):
        return {"request": bookings.submit(uid, request.get_json())}

    @app.put("/v1/requests/<key>/decision")
    @protected
    def decide(uid, key):
        data = request.get_json()
        require(isinstance(data, dict) and set(data) == {"status"})
        require(data["status"] in ("accepted", "declined"))
        return {"request": bookings.transition(uid, key, data["status"])}

    @app.put("/v1/requests/<key>/cancel")
    @protected
    def cancel(uid, key):
        require(request.get_json() == {})
        return {"request": bookings.transition(uid, key, "cancelled")}

    return app


def production():
    import firebase_admin
    from werkzeug.local import LocalProxy

    if os.getenv("FIREBASE_AUTH_EMULATOR_HOST") or os.getenv("FIRESTORE_EMULATOR_HOST"):
        raise RuntimeError("The hosted service requires live Firebase")
    firebase_admin.initialize_app(options={"projectId": PROJECT})

    # The health probe must work without loading credentials or reading Firestore.
    # Missing credentials fail data calls closed, with no sample-data fallback.
    @cache
    def service():
        return BookingService(firestore_client(PROJECT))

    return create_app(lambda: firestore_rows(service().db), verify_google, LocalProxy(service))
