"""Public catalogue projection shared by the fixture and Firestore readers."""
import json
from pathlib import Path

IDS = ("cafe", "projector")
FIXTURE = Path(__file__).with_name("catalog.json")


def public_row(doc_id, data):
    name, commune, rate = (data.get(key) for key in ("name", "commune", "dailyDzd"))
    if not all(isinstance(value, str) and value.strip() for value in (name, commune)):
        raise ValueError("Expected listing name and commune")
    if type(rate) is not int or rate <= 0:
        raise ValueError("Expected positive integer dailyDzd")
    return dict(id=doc_id, name=name.strip(), commune=commune.strip(), dailyDzd=rate)


def fixture_rows():
    return [public_row(row["id"], row) for row in json.loads(FIXTURE.read_bytes())["listings"]]


def firestore_rows(db):
    collection = db.collection("publicListings")
    docs = db.get_all([collection.document(key) for key in IDS], retry=None, timeout=10)
    rows = {doc.id: public_row(doc.id, doc.to_dict()) for doc in docs if doc.exists}
    return [rows[key] for key in IDS if key in rows]


def firestore_client(project):
    from google.cloud import firestore
    return firestore.Client(project=project)
