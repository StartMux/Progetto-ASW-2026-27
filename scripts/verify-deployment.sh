#!/bin/bash
echo "Testing BetterCallMusic APIs..."

BASE_URL="http://localhost:8080" # Using direct gateway port to be safe

echo "Creating an album..."
curl -v -X POST "$BASE_URL/album/album" \
     -H "Content-Type: application/json" \
     -d '{"titolo": "Test Album", "artista": "Test Artist", "genere": "Rock", "anno": 2024}'

echo -e "\n\n"

echo "Getting albums..."
curl -v "$BASE_URL/album/album" | grep "Test Album"

if [ $? -eq 0 ]; then
    echo -e "\nAlbum verification passed!"
else
    echo -e "\nAlbum verification failed!"
fi

echo "Creating a review..."
curl -v -X POST "$BASE_URL/recensioni/recensioni" \
     -H "Content-Type: application/json" \
     -d '{"recensore": "user1", "titoloAlbum": "Test Album", "artistaAlbum": "Test Artist", "testo": "Great album!", "sunto": "Great"}'

echo "Getting reviews..."
curl -v "$BASE_URL/recensioni/recensioni" | grep "user1"

if [ $? -eq 0 ]; then
    echo -e "\nRecensioni verification passed!"
else
    echo -e "\nRecensioni verification failed!"
fi

echo "Creating a connection..."
curl -v -X POST "$BASE_URL/connessioni/connessioni" \
     -H "Content-Type: application/json" \
     -d '{"utente": "user1", "seguito": "user2", "ruolo": "follower"}'

echo "Getting connections..."
curl -v "$BASE_URL/connessioni/connessioni" | grep "user1"

if [ $? -eq 0 ]; then
    echo -e "\nConnessioni verification passed!"
else
    echo -e "\nConnessioni verification failed!"
fi

echo "Getting followed reviews for user1..."
curl -v "$BASE_URL/recensioni-seguite/recensioniseguite/user1"

echo -e "\nVerification complete."
