#!/usr/bin/env python3
"""Eseguire in modalità Kafka, dopo il test di cancellazione, sul progetto Compose della demo."""
import json
import subprocess
import uuid
from pathlib import Path

from demo_api import FEED, REVIEWS, UPDATED, check_feeds, check_totals, request, require, review_index

ROOT = Path(__file__).resolve().parents[1]


def compose(*args, capture=False):
    return subprocess.run(["docker", "compose", *args], cwd=ROOT, text=True,
                          check=True, stdout=subprocess.PIPE if capture else None).stdout


if __name__ == "__main__":
    feeds = ["recensioni-seguite", "recensioni-seguite-2"]
    for service in feeds + ["recensioni"]:
        selected = compose("exec", "-T", service, "printenv", "BETTERMUSIC_MODE", capture=True).strip()
        require(selected == "kafka", f"{service} deve usare la modalità kafka")
    sources = ["album", "recensioni", "connessioni"]
    running = compose("ps", "--status", "running", "--services", capture=True).splitlines()
    require(all(s in running for s in sources + feeds), "Avviare prima lo stack Kafka completo")
    check_totals((8, 8, 17))
    reviews = review_index()
    expected = [[n for n in row if n != 5] for row in UPDATED]
    check_feeds(expected, reviews)
    probe_id = None
    try:
        compose("stop", "album")
        payload = {"recensore": "Probe-" + uuid.uuid4().hex, "titoloAlbum": "Kind of Blue",
                   "artistaAlbum": "Miles Davis", "sunto": "Prova autonomia", "testo": "Demo"}
        probe_id = request("POST", REVIEWS, payload)["id"]
        print("Recensione creata con album fermo usando la replica locale.")
        request("DELETE", f"{REVIEWS}/{probe_id}", expected=(204,))
        probe_id = None
        compose("stop", "recensioni", "connessioni")
        # Alice non segue il recensore di prova né il genere Jazz.
        wanted = [reviews[n] for n in expected[0]]
        wanted.sort(key=lambda r: r["id"])
        require(request("GET", FEED + "Alice") == wanted, "Feed del gateway errato")
        for service in feeds:
            raw = compose("exec", "-T", service, "wget", "-qO-", "http://127.0.0.1:8080/recensioniseguite/Alice",
                          capture=True)
            require(json.loads(raw) == wanted, f"Feed errato su {service}")
            print(f"{service}: Alice vede tutte le sei recensioni attese con le tre sorgenti ferme.")
    finally:
        compose("start", "--wait", "--wait-timeout", "360", *sources)
        if probe_id is not None:
            request("DELETE", f"{REVIEWS}/{probe_id}", expected=(204, 404), retry=(502, 503, 504))
