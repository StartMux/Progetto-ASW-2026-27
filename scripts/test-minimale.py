#!/usr/bin/env python3
from demo_api import AFTER_REVIEWS, INITIAL, UPDATED, check_feeds, check_totals, load_rows, review_index

if __name__ == "__main__":
    print("Test minimale. Sono richiesti database demo vuoti.")
    check_totals((0, 0, 0))
    for kind in ["albums", "recensioni", "connessioni"]:
        load_rows("init", kind)
    check_totals((6, 6, 14))
    check_feeds(INITIAL, review_index())

    for kind, totals, expected in [
        ("albums", (8, 6, 14), INITIAL),
        ("recensioni", (8, 9, 14), AFTER_REVIEWS),
        ("connessioni", (8, 9, 17), UPDATED),
    ]:
        print(f"Aggiornamento {kind}")
        load_rows("update", kind)
        check_totals(totals)
        check_feeds(expected, review_index())
    print("Test minimale superato.")
