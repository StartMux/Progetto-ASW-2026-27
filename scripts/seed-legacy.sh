#!/bin/bash

BASE_URL="${1:-http://localhost:8080}"

echo "🌱 Seeding Legacy Data to $BASE_URL..."

# Helper to run curl
post_data() {
    local endpoint=$1
    local data=$2
    local name=$3
    
    echo -n "  Creating $name... "
    response=$(curl -s -o /dev/null -w "%{http_code}" -X POST "$BASE_URL$endpoint" -H "Content-Type: application/json" -d "$data")
    
    if [[ "$response" == "200" || "$response" == "201" ]]; then
        echo "OK"
    else
        echo "FAILED (HTTP $response)"
    fi
}

# 1. Albums (from do-init-albums.sh)
echo "--- Albums ---"
post_data "/album/album" '{ "titolo": "The Dark Side of the Moon", "artista": "Pink Floyd", "generi": ["Rock", "Progressive Rock"] }' "The Dark Side of the Moon"
post_data "/album/album" '{ "titolo": "The Wall", "artista": "Pink Floyd", "generi": ["Progressive Rock"] }' "The Wall"
post_data "/album/album" '{ "titolo": "Selling England by the Pound", "artista": "Genesis", "generi": ["Progressive Rock"] }' "Selling England by the Pound"
post_data "/album/album" '{ "titolo": "Abbey Road", "artista": "The Beatles", "generi": ["Rock", "Pop"] }' "Abbey Road"
post_data "/album/album" '{ "titolo": "Thriller", "artista": "Michael Jackson", "generi": ["Pop", "Contemporary R&B"] }' "Thriller"
post_data "/album/album" '{ "titolo": "Kind of Blue", "artista": "Miles Davis", "generi": ["Jazz"] }' "Kind of Blue"

sleep 1 # Wait for consistency

# 2. Reviews (from do-init-recensioni.sh)
echo "--- Recensioni ---"
post_data "/recensioni/recensioni" '{ "recensore": "Woody", "titoloAlbum": "The Dark Side of the Moon", "artistaAlbum": "Pink Floyd", "sunto": "Il lato buio dell'\''animo umano", "testo": "Bla bla bla..." }' "Rev: Woody/DSOTM"
post_data "/recensioni/recensioni" '{ "recensore": "Woody", "titoloAlbum": "The Wall", "artistaAlbum": "Pink Floyd", "sunto": "Le ossessioni di Pink", "testo": "Bla bla bla..." }' "Rev: Woody/The Wall"
post_data "/recensioni/recensioni" '{ "recensore": "Woody", "titoloAlbum": "Abbey Road", "artistaAlbum": "The Beatles", "sunto": "Una collezione di canzoni superbe", "testo": "Bla bla bla..." }' "Rev: Woody/Abbey Road"
post_data "/recensioni/recensioni" '{ "recensore": "OndaRock", "titoloAlbum": "The Dark Side of the Moon", "artistaAlbum": "Pink Floyd", "sunto": "Leggendario!", "testo": "Bla bla bla..." }' "Rev: OndaRock/DSOTM"
post_data "/recensioni/recensioni" '{ "recensore": "OndaRock", "titoloAlbum": "Abbey Road", "artistaAlbum": "The Beatles", "sunto": "L'\''album dei Beatles più amato", "testo": "Bla bla bla..." }' "Rev: OndaRock/Abbey Road"
post_data "/recensioni/recensioni" '{ "recensore": "OndaRock", "titoloAlbum": "Thriller", "artistaAlbum": "Michael Jackson", "sunto": "The King of Pop!", "testo": "Bla bla bla..." }' "Rev: OndaRock/Thriller"

sleep 1

# 3. Connections (from do-init-connessioni.sh)
echo "--- Connessioni ---"
# Artists
post_data "/connessioni/connessioni" '{ "utente": "Alice", "seguito": "Pink Floyd", "ruolo": "ARTISTA"}' "Alice follows Pink Floyd"
post_data "/connessioni/connessioni" '{ "utente": "Alice", "seguito": "The Beatles", "ruolo": "ARTISTA"}' "Alice follows The Beatles"
post_data "/connessioni/connessioni" '{ "utente": "Dario", "seguito": "The Beatles", "ruolo": "ARTISTA"}' "Dario follows The Beatles"
post_data "/connessioni/connessioni" '{ "utente": "Dario", "seguito": "Michael Jackson", "ruolo": "ARTISTA"}' "Dario follows Michael Jackson"
post_data "/connessioni/connessioni" '{ "utente": "Francesca", "seguito": "Genesis", "ruolo": "ARTISTA"}' "Francesca follows Genesis"

# Reviewers
post_data "/connessioni/connessioni" '{ "utente": "Bob", "seguito": "Woody", "ruolo": "RECENSORE"}' "Bob follows Woody"
post_data "/connessioni/connessioni" '{ "utente": "Bob", "seguito": "OndaRock", "ruolo": "RECENSORE"}' "Bob follows OndaRock"
post_data "/connessioni/connessioni" '{ "utente": "Dario", "seguito": "OndaRock", "ruolo": "RECENSORE"}' "Dario follows OndaRock"
post_data "/connessioni/connessioni" '{ "utente": "Elisa", "seguito": "Woody", "ruolo": "RECENSORE"}' "Elisa follows Woody"

# Genres
post_data "/connessioni/connessioni" '{ "utente": "Carlo", "seguito": "Rock", "ruolo": "GENERE"}' "Carlo follows Rock"
post_data "/connessioni/connessioni" '{ "utente": "Carlo", "seguito": "Pop", "ruolo": "GENERE"}' "Carlo follows Pop"
post_data "/connessioni/connessioni" '{ "utente": "Elisa", "seguito": "Pop", "ruolo": "GENERE"}' "Elisa follows Pop"
post_data "/connessioni/connessioni" '{ "utente": "Elisa", "seguito": "Jazz", "ruolo": "GENERE"}' "Elisa follows Jazz"
post_data "/connessioni/connessioni" '{ "utente": "Francesca", "seguito": "Progressive Rock", "ruolo": "GENERE"}' "Francesca follows Progressive Rock"

echo "✅ Legacy Seeding Complete"
