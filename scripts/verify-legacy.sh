#!/bin/bash

BASE_URL="${1:-http://localhost:8080}"
PASSED=0
FAILED=0

GREEN='\033[0;32m'
RED='\033[0;31m'
NC='\033[0m'

log_pass() {
    ((PASSED++))
    echo -e "  ${GREEN}✓${NC} $1"
}

log_fail() {
    ((FAILED++))
    echo -e "  ${RED}✗${NC} $1"
}

check_contains() {
    if echo "$3" | grep -q "$1"; then
        log_pass "$2"
    else
        log_fail "$2 (Expected '$1' not found)"
        # echo "Debug: $3"
    fi
}

echo "🔍 Verifying Legacy Data at $BASE_URL..."

# 1. Album Validations
echo "--- Album Queries ---"
check_contains "Dark Side of the Moon" "Get All Albums" "$(curl -s $BASE_URL/album/album)"

check_contains "The Wall" "Search Album: The Wall" "$(curl -s "${BASE_URL}/album/cercaalbum?titolo=The%20Wall&artista=Pink%20Floyd")"
check_contains "Dark Side" "Search Artist: Pink Floyd (DSOTM)" "$(curl -s "${BASE_URL}/album/cercaalbum/artista/Pink%20Floyd")"
check_contains "The Wall" "Search Artist: Pink Floyd (The Wall)" "$(curl -s "${BASE_URL}/album/cercaalbum/artista/Pink%20Floyd")"

check_contains "Selling England" "Search Genre: Progressive Rock" "$(curl -s "${BASE_URL}/album/cercaalbum/genere/Progressive%20Rock")"

# 2. Review Validations
echo "--- Recensioni Queries ---"
check_contains "Woody" "Get All Reviews" "$(curl -s $BASE_URL/recensioni/recensioni)"

# Reviews by Reviewer
check_contains "Le ossessioni di Pink" "Reviews by Woody" "$(curl -s "${BASE_URL}/recensioni/cercarecensioni/recensore/Woody")"

# 3. Connection Validations
echo "--- Connessioni Queries ---"
check_contains "Pink Floyd" "Connections of Alice" "$(curl -s "${BASE_URL}/connessioni/connessioni/Alice")"
check_contains "Woody" "Connections of Bob" "$(curl -s "${BASE_URL}/connessioni/connessioni/Bob")"
check_contains "Rock" "Connections of Carlo" "$(curl -s "${BASE_URL}/connessioni/connessioni/Carlo")"

# 4. Aggregation (Recensioni Seguite)
echo "--- Recensioni Seguite Queries ---"
check_contains "Il lato buio" "Alice's Followed Reviews (DSOTM)" "$(curl -s "${BASE_URL}/recensioni-seguite/recensioniseguite/Alice")"
check_contains "Una collezione" "Bob's Followed Reviews (Woody reviewed Abbey Road)" "$(curl -s "${BASE_URL}/recensioni-seguite/recensioniseguite/Bob")"
check_contains "Leggendario" "Carlo's Followed Reviews (Rock -> DSOTM -> 'Leggendario')" "$(curl -s "${BASE_URL}/recensioni-seguite/recensioniseguite/Carlo")"

echo ""
echo -e "Legacy Verification: ${GREEN}$PASSED Passed${NC}, ${RED}$FAILED Failed${NC}"

if [ $FAILED -ne 0 ]; then
    exit 1
fi
exit 0
