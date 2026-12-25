"""One-time operator command for linking the two synthetic listings."""
from getpass import getpass

from google.cloud import firestore

from api import PROJECT
from catalog import IDS, firestore_client

ARRIVAL = {"cafe": "Demo only. Meet the manager at the cafe entrance at 09:00.",
           "projector": "Demo only. Collect the projector at reception at 09:00."}


def assign(db, uid):
    if not uid or "/" in uid:
        raise ValueError("Use a Firebase UID")
    refs = [db.collection("publicListings").document(key) for key in IDS]

    @firestore.transactional
    def apply(tx):
        user = db.collection("users").document(uid).get(transaction=tx).to_dict() or {}
        if "host" not in user.get("roles", []):
            raise ValueError("The pilot must sign in and enable Host first")
        rows = [ref.get(transaction=tx).to_dict() for ref in refs]
        if any(not row or row.get("hostUid") not in (None, uid) for row in rows):
            raise ValueError("Missing listing or a different owner is already assigned")
        for ref, row in zip(refs, rows):
            tx.update(ref, {"hostUid": uid, "arrival": row.get("arrival") or ARRIVAL[ref.id]})

    apply(db.transaction())


if __name__ == "__main__":
    assign(firestore_client(PROJECT), getpass("Pilot Firebase UID (hidden): ").strip())
    print("Both demo listings are assigned.")
