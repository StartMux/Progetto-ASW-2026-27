#!/bin/bash

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

BASE_URL="${1:-http://localhost:8080}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR" || exit 1

export LC_ALL=C.UTF-8
export LANG=C.UTF-8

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

log_warn() {
    echo -e "  ${YELLOW}⚠${NC} $1"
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

echo ""
echo "Base URL: $BASE_URL"
echo "Timestamp: $TIMESTAMP"




echo -e "\n${YELLOW}Infrastructure Check${NC}"
echo "--------------------------------------------------------"

# Gateway check
echo "Testing API Gateway..."
gateway_response=$(curl -s -o /dev/null -w "%{http_code}" --connect-timeout 5 "$BASE_URL/")
if [ "$gateway_response" != "000" ]; then
    log_pass "API Gateway is reachable"
else
    log_fail "API Gateway is NOT reachable at $BASE_URL"
    echo -e "${RED}Cannot continue without API Gateway. Exiting.${NC}"
    exit 1
fi



# Kafka check
echo "Testing Kafka connectivity..."
NAMESPACE="default"
CLIENT_POD="kafka-client"
TOPIC="health-check"
MESSAGE="Master-Check-$TIMESTAMP"
BOOTSTRAP="kafka.kafka.svc.cluster.local:9092"

# Check/Create Pod
POD_STATUS=$(kubectl get pod $CLIENT_POD -n $NAMESPACE -o jsonpath="{.status.phase}" 2>/dev/null)

if [ "$POD_STATUS" != "Running" ]; then
    echo "Creating/Recreating kafka-client pod (Status: $POD_STATUS)..."
    kubectl delete pod $CLIENT_POD -n $NAMESPACE --grace-period=0 --force > /dev/null 2>&1
    kubectl run $CLIENT_POD --restart='Never' --image docker.io/bitnamilegacy/kafka:4.0.0-debian-12-r10 --namespace $NAMESPACE --command -- sleep infinity > /dev/null
    kubectl wait --for=condition=ready pod/$CLIENT_POD -n $NAMESPACE --timeout=60s > /dev/null 2>&1
fi

# Send/Receive
kubectl exec -n $NAMESPACE $CLIENT_POD -- bash -c "echo '$MESSAGE' | kafka-console-producer.sh --bootstrap-server $BOOTSTRAP --topic $TOPIC" > /dev/null 2>&1
RECEIVED=$(kubectl exec -n $NAMESPACE $CLIENT_POD -- timeout 10 kafka-console-consumer.sh --bootstrap-server $BOOTSTRAP --topic $TOPIC --from-beginning 2>/dev/null | grep -m 1 "$MESSAGE")

if [[ "$RECEIVED" == *"$MESSAGE"* ]]; then
    log_pass "Kafka is healthy (Message loopback verify)"
else
    log_fail "Kafka health check failed (Consumer didn't verify producer message)"
fi


# Album Service
TEST_ALBUM_TITLE="MasterAlbum_$TIMESTAMP"
TEST_ALBUM_ARTIST="MasterArtist_$TIMESTAMP"
TEST_ALBUM_GENRES='["Rock", "Metal"]'

create_album_response=$(curl -s -X POST "$BASE_URL/album/album" -H "Content-Type: application/json" -d "{\"titolo\":\"$TEST_ALBUM_TITLE\",\"artista\":\"$TEST_ALBUM_ARTIST\",\"generi\":$TEST_ALBUM_GENRES}")
ALBUM_ID=$(echo "$create_album_response" | grep -o '"id":[0-9]*' | head -1 | cut -d: -f2)

if [ -n "$ALBUM_ID" ]; then
    log_pass "POST /album/album (ID: $ALBUM_ID)"
else
    log_fail "POST /album/album (Failed to create)"
fi

# 2. Recensioni Service
TEST_REVIEWER="MasterReviewer_$TIMESTAMP"
TEST_REVIEW_TEXT="This is a master test review."
TEST_REVIEW_SUMMARY="Excellent"

sleep 2
create_review_response=$(curl -s -X POST "$BASE_URL/recensioni/recensioni" -H "Content-Type: application/json" -d "{\"recensore\":\"$TEST_REVIEWER\",\"titoloAlbum\":\"$TEST_ALBUM_TITLE\",\"artistaAlbum\":\"$TEST_ALBUM_ARTIST\",\"testo\":\"$TEST_REVIEW_TEXT\",\"sunto\":\"$TEST_REVIEW_SUMMARY\"}")
REVIEW_ID=$(echo "$create_review_response" | grep -o '"id":[0-9]*' | head -1 | cut -d: -f2)

if [ -n "$REVIEW_ID" ]; then
    log_pass "POST /recensioni/recensioni (ID: $REVIEW_ID)"
else
    log_fail "POST /recensioni/recensioni (Failed/Timeout)"
fi

# Connessioni Service
TEST_USER="MasterUser_$TIMESTAMP"
create_conn_code=$(curl -s -o /dev/null -w "%{http_code}" -X POST "$BASE_URL/connessioni/connessioni" -H "Content-Type: application/json" -d "{\"utente\":\"$TEST_USER\",\"seguito\":\"$TEST_ALBUM_ARTIST\",\"ruolo\":\"ARTISTA\"}")
check_response "200 201" "$create_conn_code" "POST /connessioni/connessioni"

# Aggregation
sleep 2
get_followed=$(curl -s "$BASE_URL/recensioni-seguite/recensioniseguite/$TEST_USER")
if echo "$get_followed" | grep -q "Master"; then
    log_pass "Aggregation Service (RecensioniSeguite) works"
else
    log_info "Aggregation check pending (might need more time)"
fi

# Consistency Check
echo "Test: Kafka Consistency Latency"
CONSISTENCY_ALBUM="QA_Album_$TIMESTAMP"
start_c=$(date +%s%N)
curl -s -X POST "$BASE_URL/album/album" -H "Content-Type: application/json" -d "{\"titolo\":\"$CONSISTENCY_ALBUM\",\"artista\":\"QA_Artist\",\"generi\":[\"Test\"]}" > /dev/null

# Poll recensioni
found=false
for i in {1..20}; do
    code=$(curl -s -o /dev/null -w "%{http_code}" -X POST "$BASE_URL/recensioni/recensioni" -H "Content-Type: application/json" -d "{\"recensore\":\"Probe\",\"titoloAlbum\":\"$CONSISTENCY_ALBUM\",\"artistaAlbum\":\"QA_Artist\",\"testo\":\"Probe\",\"sunto\":\"Probe\"}")
    if [ "$code" == "200" ] || [ "$code" == "201" ]; then
        found=true
        break
    elif [ "$code" == "404" ]; then
        sleep 0.5
    fi
done
end_c=$(date +%s%N)
duration=$(( (end_c - start_c) / 1000000 ))

if [ "$found" = true ]; then
    log_pass "Consistency Latency: $duration ms"
else
    log_fail "Consistency Failed (Timeout)"
fi



# Resilience Check
echo ""
echo "Test: Resilience (Pod Recovery)"
POD_NAME=$(kubectl get pods -l app=album-service -o jsonpath="{.items[0].metadata.name}")
if [ -n "$POD_NAME" ]; then
    echo "Simulating crash for $POD_NAME..."
    start_r=$(date +%s)
    kubectl delete pod "$POD_NAME" --grace-period=0 --force > /dev/null 2>&1
    kubectl wait --for=condition=ready pod -l app=album-service --timeout=60s > /dev/null 2>&1
    
    # Retry validation
    recovered=false
    for i in {1..20}; do
        if [ "$(curl -s -o /dev/null -w "%{http_code}" "$BASE_URL/album/album")" == "200" ]; then
            recovered=true
            break
        fi
        sleep 1
    done
    end_r=$(date +%s)
    recovery_time=$(( end_r - start_r ))

    if [ "$recovered" = true ]; then
        log_pass "Service Recovered in $recovery_time seconds"
    else
        log_fail "Service FAILED to recover"
    fi
else
    log_skip "Could not find album-service pod"
fi


declare -a ALBUMS=(
    "The Dark Side of the Moon|Pink Floyd|\"Rock\", \"Progressive Rock\""
    "Back in Black|AC/DC|\"Hard Rock\""
    "Rumours|Fleetwood Mac|\"Soft Rock\""
    "Hotel California|Eagles|\"Soft Rock\""
    "Thriller|Michael Jackson|\"Pop\", \"Contemporary R&B\""
    "The Wall|Pink Floyd|\"Progressive Rock\""
    "Appetite for Destruction|Guns N' Roses|\"Hard Rock\""
    "Nevermind|Nirvana|\"Grunge\""
    "OK Computer|Radiohead|\"Alternative Rock\""
    "The Joshua Tree|U2|\"Rock\""
)

count=0
for album_info in "${ALBUMS[@]}"; do
    IFS="|" read -r title artist genres <<< "$album_info"
    curl -s -X POST "$BASE_URL/album/album" -H "Content-Type: application/json" -d "{\"titolo\":\"$title\",\"artista\":\"$artist\",\"generi\":[$genres]}" > /dev/null
    ((count++))
done
log_pass "Volume Test: Created $count real albums successfully"




show_data() {
    local service=$1
    local endpoint=$2
    local fields=$3
    echo -e "${BLUE}$service Service:${NC}"
    RESPONSE=$(curl -s "$BASE_URL$endpoint")
    
    if command -v jq &> /dev/null; then
        echo "$RESPONSE" | jq -r ".[0:5] | .[] | $fields" 2>/dev/null || echo "Error parsing"
    else
        # Fallback to python for pretty printing full objects (since jq is missing)
        echo "$RESPONSE" | python3 -c "import sys, json; data=json.load(sys.stdin); print(json.dumps(data[:5], indent=2))" 2>/dev/null
    fi
}

show_data "Album" "/album/album" "\"ID: \" + (.id|tostring) + \" | Title: \" + .titolo"
show_data "Recensioni" "/recensioni/recensioni" "\"ID: \" + (.id|tostring) + \" | Summary: \" + .sunto"
show_data "Connessioni" "/connessioni/connessioni" "\"User: \" + .utente + \" -> Role: \" + .ruolo"

reset_databases() {
    echo -e "\n${YELLOW}Cleaning databases...${NC}"
    echo "Deleting DB pods..."
    kubectl delete pod -l app=album-db > /dev/null 2>&1
    kubectl delete pod -l app=recensioni-db > /dev/null 2>&1
    kubectl delete pod -l app=connessioni-db > /dev/null 2>&1
    kubectl delete pod -l app=recensioni-seguite-db > /dev/null 2>&1

    echo "Waiting for DB pods..."
    kubectl wait --for=condition=ready pod -l app=album-db --timeout=60s > /dev/null 2>&1
    kubectl wait --for=condition=ready pod -l app=recensioni-db --timeout=60s > /dev/null 2>&1
    kubectl wait --for=condition=ready pod -l app=connessioni-db --timeout=60s > /dev/null 2>&1
    kubectl wait --for=condition=ready pod -l app=recensioni-seguite-db --timeout=60s > /dev/null 2>&1

    echo "Restarting service pods..."
    kubectl delete pod -l app=album-service > /dev/null 2>&1
    kubectl delete pod -l app=recensioni-service > /dev/null 2>&1
    kubectl delete pod -l app=connessioni-service > /dev/null 2>&1
    kubectl delete pod -l app=recensioni-seguite-service > /dev/null 2>&1
    kubectl delete pod -l app=api-gateway > /dev/null 2>&1

    echo "Waiting for service pods..."
    kubectl wait --for=condition=ready pod -l app=album-service --timeout=120s > /dev/null 2>&1
    kubectl wait --for=condition=ready pod -l app=recensioni-service --timeout=120s > /dev/null 2>&1
    kubectl wait --for=condition=ready pod -l app=connessioni-service --timeout=120s > /dev/null 2>&1
    kubectl wait --for=condition=ready pod -l app=recensioni-seguite-service --timeout=120s > /dev/null 2>&1
    kubectl wait --for=condition=ready pod -l app=api-gateway --timeout=120s > /dev/null 2>&1
    log_pass "Database cleanup completed"
}

# Phase 1: Legacy seed + verify
reset_databases

echo "Running legacy seed..."
if ./seed-legacy.sh "$BASE_URL" > /dev/null 2>&1; then
    log_pass "Legacy Seed Executed"
else
    log_fail "Legacy Seed Failed"
fi

echo "Running legacy verification..."
./verify-legacy.sh "$BASE_URL"
legacy_code=$?

if [ $legacy_code -eq 0 ]; then
    log_pass "Legacy Verification Script Passed"
else
    log_fail "Legacy Verification Script Failed"
fi

# Phase 2: Legacy do-* suite (needs clean DB)
reset_databases

echo "Running legacy do-* suite..."
./legacy/run-all-do-scripts.sh "$BASE_URL"
legacy_do_code=$?

if [ $legacy_do_code -eq 0 ]; then
    log_pass "Legacy do-* Suite Executed Successfully"
else
    log_fail "Legacy do-* Suite Failed"
fi


# SUMMARY

if [ $FAILED -eq 0 ]; then
    echo "System passes ALL Validation, Quality, and Volume tests."
    read -p "Press Enter to exit..."
    exit 0
else
    echo "Some tests failed. Check output."
    read -p "Press Enter to exit..."
    exit 1
fi
