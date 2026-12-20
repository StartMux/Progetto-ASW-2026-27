#!/usr/bin/env python3
from demo_api import REVIEWS, UPDATED, check_feeds, check_totals, request, require, review_index

if __name__ == "__main__":
    print("Cancellazione sul dataset aggiornato del test minimale.")
    check_totals((8, 9, 17))
    reviews = review_index()
    check_feeds(UPDATED, reviews)
    # La quinta recensione del dataset è quella di OndaRock su Abbey Road.
    target = reviews[5]
    path = f"{REVIEWS}/{target['id']}"
    require(request("GET", path)["sunto"] == target["sunto"], "Recensione bersaglio inattesa")
    request("DELETE", path, expected=(204,))
    request("GET", path, expected=(404,))
    request("DELETE", path, expected=(404,))
    check_totals((8, 8, 17))
    require(5 not in review_index(), "Recensione ancora presente nella lista")
    by_album = request("GET", f"/recensioni/cercarecensioni/album/{target['albumId']}")
    by_author = request("GET", "/recensioni/cercarecensioni/recensore/OndaRock")
    require(all(r["id"] != target["id"] for r in by_album + by_author), "Recensione ancora ricercabile")
    check_feeds([[n for n in row if n != 5] for row in UPDATED], reviews)
    print("Cancellazione superata. Seconda DELETE e GET sul dettaglio restituiscono 404.")
