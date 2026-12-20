"""Client e risultati attesi per il dataset BetterMusic del corso."""
import json
import os
import time
from pathlib import Path
from urllib.error import HTTPError
from urllib.request import Request, urlopen

BASE = os.environ.get("BASE_URL", "http://localhost:8080").rstrip("/")
DATA = json.loads(Path(__file__).with_name("dati-test.json").read_text(encoding="utf-8"))
ALBUMS = "/album/album"
REVIEWS = "/recensioni/recensioni"
FOLLOWS = "/connessioni/connessioni"
FEED = "/recensioni-seguite/recensioniseguite/"
USERS = ["Alice", "Bob", "Carlo", "Dario", "Elisa", "Francesca"]
# I numeri indicano la posizione nel dataset, indipendente dagli ID assegnati dal DB.
INITIAL = [[1,2,3,4,5], [1,2,3,4,5,6], [1,3,4,5,6], [3,4,5,6], [1,2,3,5,6], [1,2,4]]
AFTER_REVIEWS = [[1,2,3,4,5,8], [1,2,3,4,5,6,7,8], [1,3,4,5,6,7,8],
                 [3,4,5,6,8], [1,2,3,5,6,7,8,9], [1,2,4]]
UPDATED = [[1,2,3,4,5,7,8], [1,2,3,7,9], [1,3,4,5,6,7,8,9],
           [3,4,5,6,8], [1,2,3,5,6,7,8,9], [1,2,4]]
TIMEOUT = float(os.environ.get("TEST_TIMEOUT", "60"))


def require(condition, message):
    if not condition:
        raise SystemExit(message)


def request(method, path, body=None, *, expected=(200,), retry=()):
    data = json.dumps(body).encode() if body is not None else None
    req = Request(BASE + path, data=data, method=method, headers={"Content-Type": "application/json"})
    deadline = time.monotonic() + TIMEOUT
    while True:
        try:
            with urlopen(req, timeout=10) as response:
                status, raw = response.status, response.read()
        except HTTPError as error:
            status, raw = error.code, error.read()
        if status in expected:
            return json.loads(raw) if raw and status < 400 else None
        if status not in retry or time.monotonic() >= deadline:
            raise SystemExit(f"{method} {path}: HTTP {status}, atteso {expected}. {raw[:300]!r}")
        time.sleep(0.3)


def check_totals(expected):
    counts = tuple(len(request("GET", path, retry=(503,))) for path in (ALBUMS, REVIEWS, FOLLOWS))
    require(counts == expected, f"Album/recensioni/connessioni: attesi {expected}, trovati {counts}")
    print(f"Album {counts[0]}, recensioni {counts[1]}, connessioni {counts[2]}")


def load_rows(phase, kind):
    for row in DATA[phase][kind]:
        if kind == "albums":
            result = request("POST", ALBUMS, row)
        elif kind == "recensioni":
            # Un 404 per un album appena inserito indica che il POST non ha scritto.
            result = request("POST", REVIEWS, row, retry=(404,))
        else:
            body = {k: v for k, v in row.items() if k != "method"}
            result = request(row["method"], FOLLOWS, body)
        require(isinstance(result, dict) and isinstance(result.get("id"), int),
                f"Risposta inattesa durante {phase}/{kind}: {result}")
        print(json.dumps(result, ensure_ascii=False))


def review_index():
    summaries = {r["sunto"]: i for i, r in enumerate(DATA["init"]["recensioni"] + DATA["update"]["recensioni"], 1)}
    result = {}
    for review in request("GET", REVIEWS):
        index = summaries.get(review["sunto"])
        require(index is not None and index not in result, f"Recensione inattesa o duplicata: {review}")
        result[index] = {"id": review["id"], "recensore": review["recensore"],
                         "albumId": review["idAlbum"], "sunto": review["sunto"]}
    return result


def check_feeds(expected, reviews):
    for user, numbers in zip(USERS + ["UtenteSenzaFollow"], expected + [[]], strict=True):
        wanted = sorted((reviews[n] for n in numbers), key=lambda r: r["id"])
        deadline = time.monotonic() + TIMEOUT
        while True:
            actual = request("GET", FEED + user, retry=(503,))
            if actual == wanted:
                break
            if time.monotonic() >= deadline:
                raise SystemExit(f"Feed di {user}: atteso {wanted}, ricevuto {actual}")
            time.sleep(0.3)
        print(f"  {user}: {len(actual)} recensioni, ID e contenuto corretti")

if __name__ == "__main__":
    import argparse
    parser = argparse.ArgumentParser(description="Carica una parte del dataset del corso.")
    parser.add_argument("phase", choices=DATA.keys())
    parser.add_argument("kind", choices=["albums", "recensioni", "connessioni"])
    args = parser.parse_args()
    load_rows(args.phase, args.kind)
