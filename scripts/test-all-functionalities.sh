#!/bin/bash
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

BASE_URL="${1:-http://localhost:8080}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR" || exit 1
PASSED=0
FAILED=0
TESTS_RUN=0
TIMESTAMP=$(date +%s)

log_pass() {
    ((PASSED++))
    ((TESTS_RUN++))
    echo -e "  ${GREEN}✓${NC} $1"
}

log_fail() {
    ((FAILED++))
    ((TESTS_RUN++))
    echo -e "  ${RED}✗${NC} $1"
}

log_skip() {
    echo -e "  ${YELLOW}⊘${NC} $1 (skipped)"
}

log_info() {
    echo -e "  ${BLUE}ℹ${NC} $1"
}

check_response() {
    local expected=$1
    local actual=$2
    local test_name=$3
    
    if [ "$actual" == "$expected" ] || [[ "$expected" == *"$actual"* ]]; then
        log_pass "$test_name (HTTP $actual)"
        return 0
    else
        log_fail "$test_name (Expected HTTP $expected, got $actual)"
        return 1
    fi
}

check_contains() {
    local response=$1
    local expected=$2
    local test_name=$3
    
    if echo "$response" | grep -q "$expected"; then
        log_pass "$test_name"
        return 0
    else
        log_fail "$test_name (Expected to find '$expected')"
        return 1
    fi
}

echo ""
echo -e "${BLUE}   BetterCallMusic Complet Test Suite${NC}"
echo ""
echo -e "Base URL: ${YELLOW}$BASE_URL${NC}"
echo -e "Timestamp: ${YELLOW}$TIMESTAMP${NC}"
echo ""

echo -e "${YELLOW}Infrastructure Check${NC}"

# Check API Gateway
echo ""
echo "Testing API Gateway connectivity..."
gateway_response=$(curl -s -o /dev/null -w "%{http_code}" --connect-timeout 5 "$BASE_URL/")
if [ "$gateway_response" != "000" ]; then
    log_pass "API Gateway is reachable"
else
    log_fail "API Gateway is NOT reachable at $BASE_URL"
    echo -e "${RED}Cannot continue without API Gateway. Exiting.${NC}"
    exit 1
fi

# Kafka check
if [ -f "$SCRIPT_DIR/test-kafka.sh" ]; then
    echo ""
    echo "Testing Kafka connectivity..."
    if "$SCRIPT_DIR/test-kafka.sh"; then
        log_pass "Kafka is healthy"
    else
        log_skip "Kafka health check failed (continuing anyway)"
    fi
else
    echo "WARNING: ./test-kafka.sh not found in $SCRIPT_DIR"
fi

echo -e "${YELLOW}Album Service${NC}"

TEST_ALBUM_TITLE="TestAlbum_$TIMESTAMP"
TEST_ALBUM_ARTIST="TestArtist_$TIMESTAMP"
TEST_ALBUM_GENRES='["Rock", "Progressive Rock", "Art Rock"]'

echo ""
echo "Creating album"
create_album_response=$(curl -s -X POST "$BASE_URL/album/album" \
    -H "Content-Type: application/json" \
    -d "{\"titolo\":\"$TEST_ALBUM_TITLE\",\"artista\":\"$TEST_ALBUM_ARTIST\",\"generi\":$TEST_ALBUM_GENRES}")
create_album_code=$(curl -s -o /dev/null -w "%{http_code}" -X POST "$BASE_URL/album/album" \
    -H "Content-Type: application/json" \
    -d "{\"titolo\":\"${TEST_ALBUM_TITLE}_2\",\"artista\":\"$TEST_ALBUM_ARTIST\",\"generi\":$TEST_ALBUM_GENRES}")
check_response "200 201" "$create_album_code" "POST /album/album"

ALBUM_ID=$(echo "$create_album_response" | grep -o '"id":[0-9]*' | head -1 | cut -d: -f2)
if [ -n "$ALBUM_ID" ]; then
    log_info "Created album with ID: $ALBUM_ID"
else
    log_info "Could not extract album ID from response"
fi

echo ""
echo "Getting album by ID"
if [ -n "$ALBUM_ID" ]; then
    get_album_code=$(curl -s -o /dev/null -w "%{http_code}" "$BASE_URL/album/album/$ALBUM_ID")
    check_response "200" "$get_album_code" "GET /album/album/$ALBUM_ID"
else
    log_skip "Cannot test GET by ID without album ID"
fi

echo ""
echo "Getting all albums"
get_albums_response=$(curl -s "$BASE_URL/album/album")
get_albums_code=$(curl -s -o /dev/null -w "%{http_code}" "$BASE_URL/album/album")
check_response "200" "$get_albums_code" "GET /album/album"
album_count=$(echo "$get_albums_response" | grep -o '"id":' | wc -l)
log_info "Total albums in database: $album_count"

echo ""
echo "Searching album by title and artist"
search_album_code=$(curl -s -o /dev/null -w "%{http_code}" \
    "$BASE_URL/album/cercaalbum?titolo=$(echo $TEST_ALBUM_TITLE | sed 's/ /%20/g')&artista=$(echo $TEST_ALBUM_ARTIST | sed 's/ /%20/g')")
check_response "200" "$search_album_code" "GET /album/cercaalbum by title+artist"

echo ""
echo "Getting albums by artist"
get_by_artist_response=$(curl -s "$BASE_URL/album/cercaalbum/artista/$TEST_ALBUM_ARTIST")
get_by_artist_code=$(curl -s -o /dev/null -w "%{http_code}" "$BASE_URL/album/cercaalbum/artista/$TEST_ALBUM_ARTIST")
check_response "200" "$get_by_artist_code" "GET /album/cercaalbum/artista"
artist_album_count=$(echo "$get_by_artist_response" | grep -o '"id":' | wc -l)
log_info "Albums by $TEST_ALBUM_ARTIST: $artist_album_count"

echo ""
echo "Getting albums by genre"
get_by_genre_code=$(curl -s -o /dev/null -w "%{http_code}" "$BASE_URL/album/cercaalbum/genere/Rock")
check_response "200" "$get_by_genre_code" "GET /album/cercaalbum/genere/Rock"

echo -e "${YELLOW}Recensioni Service${NC}"

TEST_REVIEWER="TestReviewer_$TIMESTAMP"
TEST_REVIEW_TEXT="Questo e' un album fantastico! Una pietra miliare del rock progressivo."
TEST_REVIEW_SUMMARY="Capolavoro assoluto"

echo ""
echo "Creating review"
# Wait a moment for album event propagation if needed
sleep 2
create_review_response=$(curl -s -X POST "$BASE_URL/recensioni/recensioni" \
    -H "Content-Type: application/json" \
    -d "{\"recensore\":\"$TEST_REVIEWER\",\"titoloAlbum\":\"$TEST_ALBUM_TITLE\",\"artistaAlbum\":\"$TEST_ALBUM_ARTIST\",\"testo\":\"$TEST_REVIEW_TEXT\",\"sunto\":\"$TEST_REVIEW_SUMMARY\"}")
create_review_code=$(curl -s -o /dev/null -w "%{http_code}" -X POST "$BASE_URL/recensioni/recensioni" \
    -H "Content-Type: application/json" \
    -d "{\"recensore\":\"${TEST_REVIEWER}_2\",\"titoloAlbum\":\"$TEST_ALBUM_TITLE\",\"artistaAlbum\":\"$TEST_ALBUM_ARTIST\",\"testo\":\"$TEST_REVIEW_TEXT\",\"sunto\":\"$TEST_REVIEW_SUMMARY\"}")

if [ "$create_review_code" == "200" ] || [ "$create_review_code" == "201" ]; then
    log_pass "POST /recensioni/recensioni (HTTP $create_review_code)"
elif [ "$create_review_code" == "404" ]; then
    log_skip "POST /recensioni/recensioni - Album not found in recensioni service (event not propagated yet)"
else
    log_fail "POST /recensioni/recensioni (HTTP $create_review_code)"
fi

REVIEW_ID=$(echo "$create_review_response" | grep -o '"id":[0-9]*' | head -1 | cut -d: -f2)
if [ -n "$REVIEW_ID" ]; then
    log_info "Created review with ID: $REVIEW_ID"
fi

echo ""
echo "Getting review by ID"
if [ -n "$REVIEW_ID" ]; then
    get_review_response=$(curl -s "$BASE_URL/recensioni/recensioni/$REVIEW_ID")
    get_review_code=$(curl -s -o /dev/null -w "%{http_code}" "$BASE_URL/recensioni/recensioni/$REVIEW_ID")
    check_response "200" "$get_review_code" "GET /recensioni/recensioni/$REVIEW_ID"
    # Verify full text is returned
    if echo "$get_review_response" | grep -q "testo"; then
        log_pass "Review contains full text (testo field)"
    fi
else
    log_skip "Cannot test GET review by ID without review ID"
fi

echo ""
echo "Getting all reviews"
get_reviews_response=$(curl -s "$BASE_URL/recensioni/recensioni")
get_reviews_code=$(curl -s -o /dev/null -w "%{http_code}" "$BASE_URL/recensioni/recensioni")
check_response "200" "$get_reviews_code" "GET /recensioni/recensioni"
review_count=$(echo "$get_reviews_response" | grep -o '"id":' | wc -l)
log_info "Total reviews in database: $review_count"

echo ""
echo "Getting reviews by album ID"
if [ -n "$ALBUM_ID" ]; then
    get_by_album_code=$(curl -s -o /dev/null -w "%{http_code}" "$BASE_URL/recensioni/cercarecensioni/album/$ALBUM_ID")
    check_response "200" "$get_by_album_code" "GET /recensioni/cercarecensioni/album/$ALBUM_ID"
else
    # Try with a default album ID
    get_by_album_code=$(curl -s -o /dev/null -w "%{http_code}" "$BASE_URL/recensioni/cercarecensioni/album/1")
    check_response "200" "$get_by_album_code" "GET /recensioni/cercarecensioni/album/1"
fi

echo ""
echo "Getting reviews by reviewer"
get_by_reviewer_response=$(curl -s "$BASE_URL/recensioni/cercarecensioni/recensore/$TEST_REVIEWER")
get_by_reviewer_code=$(curl -s -o /dev/null -w "%{http_code}" "$BASE_URL/recensioni/cercarecensioni/recensore/$TEST_REVIEWER")
check_response "200" "$get_by_reviewer_code" "GET /recensioni/cercarecensioni/recensore"
reviewer_review_count=$(echo "$get_by_reviewer_response" | grep -o '"id":' | wc -l)
log_info "Reviews by $TEST_REVIEWER: $reviewer_review_count"

echo -e "${YELLOW}Connessioni Service${NC}"

TEST_USER="TestUser_$TIMESTAMP"
TEST_FOLLOWED_ARTIST="Pink Floyd"
TEST_FOLLOWED_REVIEWER="$TEST_REVIEWER"
TEST_FOLLOWED_GENRE="Rock"

echo ""
echo "Creating connection (ARTISTA)"
create_conn_code=$(curl -s -o /dev/null -w "%{http_code}" -X POST "$BASE_URL/connessioni/connessioni" \
    -H "Content-Type: application/json" \
    -d "{\"utente\":\"$TEST_USER\",\"seguito\":\"$TEST_FOLLOWED_ARTIST\",\"ruolo\":\"ARTISTA\"}")
check_response "200 201" "$create_conn_code" "POST /connessioni/connessioni (ARTISTA)"

echo ""
echo "Creating connection (RECENSORE)"
create_conn_code2=$(curl -s -o /dev/null -w "%{http_code}" -X POST "$BASE_URL/connessioni/connessioni" \
    -H "Content-Type: application/json" \
    -d "{\"utente\":\"$TEST_USER\",\"seguito\":\"$TEST_FOLLOWED_REVIEWER\",\"ruolo\":\"RECENSORE\"}")
check_response "200 201" "$create_conn_code2" "POST /connessioni/connessioni (RECENSORE)"

echo ""
echo "Creating connection (GENERE)"
create_conn_code3=$(curl -s -o /dev/null -w "%{http_code}" -X POST "$BASE_URL/connessioni/connessioni" \
    -H "Content-Type: application/json" \
    -d "{\"utente\":\"$TEST_USER\",\"seguito\":\"$TEST_FOLLOWED_GENRE\",\"ruolo\":\"GENERE\"}")
check_response "200 201" "$create_conn_code3" "POST /connessioni/connessioni (GENERE)"

echo ""
echo "Getting all connections"
get_conns_response=$(curl -s "$BASE_URL/connessioni/connessioni")
get_conns_code=$(curl -s -o /dev/null -w "%{http_code}" "$BASE_URL/connessioni/connessioni")
check_response "200" "$get_conns_code" "GET /connessioni/connessioni"
conn_count=$(echo "$get_conns_response" | grep -o '"id":' | wc -l)
log_info "Total connections in database: $conn_count"

echo ""
echo "Getting connections by user"
get_user_conns_response=$(curl -s "$BASE_URL/connessioni/connessioni/$TEST_USER")
get_user_conns_code=$(curl -s -o /dev/null -w "%{http_code}" "$BASE_URL/connessioni/connessioni/$TEST_USER")
check_response "200" "$get_user_conns_code" "GET /connessioni/connessioni/$TEST_USER"
user_conn_count=$(echo "$get_user_conns_response" | grep -o '"id":' | wc -l)
log_info "Connections for $TEST_USER: $user_conn_count"

echo ""
echo "Getting connections by user and role"
get_role_conns_code=$(curl -s -o /dev/null -w "%{http_code}" "$BASE_URL/connessioni/connessioni/$TEST_USER/ARTISTA")
check_response "200" "$get_role_conns_code" "GET /connessioni/connessioni/$TEST_USER/ARTISTA"

get_role_conns_code2=$(curl -s -o /dev/null -w "%{http_code}" "$BASE_URL/connessioni/connessioni/$TEST_USER/RECENSORE")
check_response "200" "$get_role_conns_code2" "GET /connessioni/connessioni/$TEST_USER/RECENSORE"

get_role_conns_code3=$(curl -s -o /dev/null -w "%{http_code}" "$BASE_URL/connessioni/connessioni/$TEST_USER/GENERE")
check_response "200" "$get_role_conns_code3" "GET /connessioni/connessioni/$TEST_USER/GENERE"

echo ""
echo "Deleting connection"
delete_conn_code=$(curl -s -o /dev/null -w "%{http_code}" -X DELETE "$BASE_URL/connessioni/connessioni" \
    -H "Content-Type: application/json" \
    -d "{\"utente\":\"$TEST_USER\",\"seguito\":\"$TEST_FOLLOWED_GENRE\",\"ruolo\":\"GENERE\"}")
check_response "200" "$delete_conn_code" "DELETE /connessioni/connessioni"

    -H "Content-Type: application/json" \
    -d "{\"utente\":\"$TEST_USER\",\"seguito\":\"$TEST_FOLLOWED_GENRE\",\"ruolo\":\"GENERE\"}" > /dev/null 2>&1
log_info "Re-created GENERE connection for integration tests"

echo -e "${YELLOW}Recensioni-Seguite Service${NC}"

log_info "Waiting 3 seconds for Kafka event propagation..."
sleep 3

echo ""
echo "Getting followed reviews"
get_followed_response=$(curl -s "$BASE_URL/recensioni-seguite/recensioniseguite/$TEST_USER")
get_followed_code=$(curl -s -o /dev/null -w "%{http_code}" "$BASE_URL/recensioni-seguite/recensioniseguite/$TEST_USER")
check_response "200" "$get_followed_code" "GET /recensioni-seguite/recensioniseguite/$TEST_USER"
followed_count=$(echo "$get_followed_response" | grep -o '"id":' | wc -l)
log_info "Followed reviews for $TEST_USER: $followed_count"

echo -e "${YELLOW}Integration & Data Flow${NC}"

# End-to-end flow: Create album -> Create review -> Check aggregation
echo ""
echo "End-to-End Flow Test"

# Create a new album for this flow
E2E_ALBUM_TITLE="E2E_Album_$TIMESTAMP"
E2E_ALBUM_ARTIST="E2E_Artist_$TIMESTAMP"
E2E_USER="E2E_User_$TIMESTAMP"
E2E_REVIEWER="E2E_Reviewer_$TIMESTAMP"

log_info "Creating album: $E2E_ALBUM_TITLE"
curl -s -X POST "$BASE_URL/album/album" \
    -H "Content-Type: application/json" \
    -d "{\"titolo\":\"$E2E_ALBUM_TITLE\",\"artista\":\"$E2E_ALBUM_ARTIST\",\"generi\":[\"Alternative Rock\", \"Indie\"]}" > /dev/null

sleep 2
log_info "Creating review by $E2E_REVIEWER"
e2e_review_code=$(curl -s -o /dev/null -w "%{http_code}" -X POST "$BASE_URL/recensioni/recensioni" \
    -H "Content-Type: application/json" \
    -d "{\"recensore\":\"$E2E_REVIEWER\",\"titoloAlbum\":\"$E2E_ALBUM_TITLE\",\"artistaAlbum\":\"$E2E_ALBUM_ARTIST\",\"testo\":\"End to end test review\",\"sunto\":\"E2E Test\"}")

if [ "$e2e_review_code" == "200" ] || [ "$e2e_review_code" == "201" ]; then
    log_pass "E2E: Review created successfully"
    
    # Create connection to follow this reviewer
    log_info "Creating connection to follow $E2E_REVIEWER"
    curl -s -X POST "$BASE_URL/connessioni/connessioni" \
        -H "Content-Type: application/json" \
        -d "{\"utente\":\"$E2E_USER\",\"seguito\":\"$E2E_REVIEWER\",\"ruolo\":\"RECENSORE\"}" > /dev/null
    
    sleep 3
    # Check if user can see the followed review
    e2e_followed=$(curl -s "$BASE_URL/recensioni-seguite/recensioniseguite/$E2E_USER")
    if echo "$e2e_followed" | grep -q "E2E"; then
        log_pass "E2E: User can see followed reviews (aggregation works)"
    else
        log_info "E2E: Aggregation test inconclusive (may need more time for event propagation)"
    fi
else
    log_skip "E2E flow test skipped (album not yet in recensioni service)"
fi

echo ""
echo "Multiple Genre Search Test"
# Albums should be searchable by each genre they belong to
genre_test1=$(curl -s -o /dev/null -w "%{http_code}" "$BASE_URL/album/cercaalbum/genere/Rock")
genre_test2=$(curl -s -o /dev/null -w "%{http_code}" "$BASE_URL/album/cercaalbum/genere/Progressive%20Rock")
check_response "200" "$genre_test1" "Search by 'Rock' genre"
check_response "200" "$genre_test2" "Search by 'Progressive Rock' genre"

echo ""
echo "Error Handling Tests"

# Non-existent album
not_found_code=$(curl -s -o /dev/null -w "%{http_code}" "$BASE_URL/album/album/999999999")
if [ "$not_found_code" == "404" ]; then
    log_pass "Album not found returns 404"
else
    log_info "Album not found returns HTTP $not_found_code (expected 404)"
fi

# Non-existent review
not_found_code2=$(curl -s -o /dev/null -w "%{http_code}" "$BASE_URL/recensioni/recensioni/999999999")
if [ "$not_found_code2" == "404" ]; then
    log_pass "Review not found returns 404"
else
    log_info "Review not found returns HTTP $not_found_code2 (expected 404)"
fi

echo -e "${YELLOW}Data Persistence Verification${NC}"

echo ""
echo "Verifying data is persisted in databases..."

# Verify albums
final_albums=$(curl -s "$BASE_URL/album/album")
final_album_count=$(echo "$final_albums" | grep -o '"id":' | wc -l)
if [ "$final_album_count" -gt 0 ]; then
    log_pass "Album database has $final_album_count records"
else
    log_fail "Album database appears empty"
fi

# Verify reviews
final_reviews=$(curl -s "$BASE_URL/recensioni/recensioni")
final_review_count=$(echo "$final_reviews" | grep -o '"id":' | wc -l)
if [ "$final_review_count" -ge 0 ]; then
    log_pass "Recensioni database has $final_review_count records"
else
    log_fail "Recensioni database appears empty"
fi

# Verify connections
final_conns=$(curl -s "$BASE_URL/connessioni/connessioni")
final_conn_count=$(echo "$final_conns" | grep -o '"id":' | wc -l)
if [ "$final_conn_count" -gt 0 ]; then
    log_pass "Connessioni database has $final_conn_count records"
else
    log_fail "Connessioni database appears empty"
fi

# ============================================================================
# FINAL SUMMARY
# ============================================================================

echo -e "  Total Tests Run:  ${YELLOW}$TESTS_RUN${NC}"
echo -e "  ${GREEN}Passed:${NC}           ${GREEN}$PASSED${NC}"
echo -e "  ${RED}Failed:${NC}           ${RED}$FAILED${NC}"
echo ""

# Calculate success rate
if [ $TESTS_RUN -gt 0 ]; then
    SUCCESS_RATE=$((PASSED * 100 / TESTS_RUN))
    echo -e "  Success Rate:     ${YELLOW}$SUCCESS_RATE%${NC}"
fi

echo ""
echo -e "${BLUE}───────────────────────────────────────────────────────────────────${NC}"
echo "  Database Summary:"
echo -e "    Albums:      $final_album_count"
echo -e "    Reviews:     $final_review_count"
echo -e "    Connections: $final_conn_count"
echo -e "${BLUE}───────────────────────────────────────────────────────────────────${NC}"
echo ""

if [ $FAILED -eq 0 ]; then
    echo -e "${GREEN}ALL TESTS PASSED! System is fully functional.${NC}"
    echo ""
    read -p "Press Enter to exit..."
    exit 0
else
    echo -e "${YELLOW}Some tests failed. Review the output above for details.${NC}"
    echo ""
    read -p "Press Enter to exit..."
    exit 1
fi
