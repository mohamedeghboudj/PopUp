"""Create missing synthetic documents. Existing operator edits are preserved."""
import argparse

from catalog import fixture_rows, firestore_client


def seed(db):
    from google.api_core.exceptions import AlreadyExists
    collection = db.collection("publicListings")
    for row in fixture_rows():
        doc_id = row.pop("id")
        try:
            collection.document(doc_id).create(row, timeout=30)
            print(f"Created {doc_id}")
        except AlreadyExists:
            print(f"Already present: {doc_id}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--project", required=True)
    seed(firestore_client(parser.parse_args().project))
