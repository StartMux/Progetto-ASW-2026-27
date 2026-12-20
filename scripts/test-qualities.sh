#!/bin/bash
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

BASE_URL="http://localhost:8080"
TIMESTAMP=$(date +%s)

# Helper functions
log_pass() { echo -e "${GREEN}✓ $1${NC}"; }
log_fail() { echo -e "${RED}✗ $1${NC}"; }
log_info() { echo -e "${BLUE}ℹ $1${NC}"; }
log_warn() { echo -e "${YELLOW}⚠ $1${NC}"; }

echo -e "\n${YELLOW}Quality Assurance Tests${NC}"
echo "Timestamp: $TIMESTAMP"

echo -e "\n${YELLOW}Kafka Latency${NC}"

TEST_ALBUM="ConsistencyCheck_$TIMESTAMP"
TEST_ARTIST="QA_Artist"
TEST_GENRE="Quality"

echo "Creating Album '$TEST_ALBUM'..."
start_time=$(date +%s%N)
create_response=$(curl -s -X POST "$BASE_URL/album/album" \
    -H "Content-Type: application/json" \
    -d "{\"titolo\":\"$TEST_ALBUM\",\"artista\":\"$TEST_ARTIST\",\"generi\":[\"$TEST_GENRE\"]}")

if [[ "$create_response" == *"id"* ]]; then
    ALBUM_ID=$(echo $create_response | grep -o '"id":[^,]*' | cut -d':' -f2 | tr -d ' ')
    log_pass "Album created (ID: $ALBUM_ID)"
else
    log_fail "Failed to create album. Response: $create_response"
    exit 1
fi

echo "Polling Recensioni Service for Album ID $ALBUM_ID..."
found=false
retries=0
max_retries=20 # 20 * 0.5s = 10s max

while [ $retries -lt $max_retries ]; do
    
    attempt_response_code=$(curl -s -o /dev/null -w "%{http_code}" -X POST "$BASE_URL/recensioni/recensioni" \
        -H "Content-Type: application/json" \
        -d "{\"recensore\":\"Probe\",\"titoloAlbum\":\"$TEST_ALBUM\",\"artistaAlbum\":\"$TEST_ARTIST\",\"testo\":\"Probe\",\"sunto\":\"Probe\"}")

    if [ "$attempt_response_code" == "201" ] || [ "$attempt_response_code" == "200" ]; then
        found=true
        break
    elif [ "$attempt_response_code" == "404" ]; then
        # Album not found yet
        sleep 0.5
    else
        echo "Unexpected response: $attempt_response_code"
        sleep 0.5
    fi
    retries=$((retries + 1))
done

end_time=$(date +%s%N)
duration=$(( (end_time - start_time) / 1000000 )) # ms

if [ "$found" = true ]; then
    log_pass "Consistency Achieved!"
    log_info "Propagation Latency: ${duration} ms"
    
    if [ $duration -lt 5000 ]; then
        log_pass "Result: PASS (< 5000ms)"
    else
        log_warn "Result: WARNING (High Latency)"
    fi
else
    log_fail "Consistency Failed (Timeout after 10s)"
    exit 1
fi

echo -e "\n${YELLOW}Resilience${NC}"

NAMESPACE="default"
POD_NAME=$(kubectl get pods -l app=album-service -o jsonpath="{.items[0].metadata.name}")

if [ -z "$POD_NAME" ]; then
    log_fail "Could not find album-service pod"
    exit 1
fi

echo "Active Pod: $POD_NAME"
echo "Deleting pod to simulate crash..."
start_time_res=$(date +%s)

kubectl delete pod "$POD_NAME" --grace-period=0 --force > /dev/null 2>&1

echo "Waiting for recovery..."
kubectl wait --for=condition=ready pod -l app=album-service --timeout=60s > /dev/null 2>&1

end_time_res=$(date +%s)
recovery_time=$(( end_time_res - start_time_res ))

echo "Back online! Verifying API availability..."
# Poll for availability (Gateway might need time to refresh routes)
recovered=false
start_poll=$(date +%s)
for i in {1..20}; do
    api_check=$(curl -s -o /dev/null -w "%{http_code}" "$BASE_URL/album/album")
    if [ "$api_check" == "200" ]; then
        recovered=true
        break
    fi
    sleep 1
done

end_time_res=$(date +%s)
recovery_time=$(( end_time_res - start_time_res ))

if [ "$recovered" = true ]; then
    log_pass "Service recovered and is responding."
    log_info "Recovery Time (RTO): ${recovery_time} seconds"
    
    if [ $recovery_time -lt 60 ]; then
         log_pass "Result: PASS (< 60s)"
         read -p "Press Enter to exit..."
    else
         log_warn "Result: WARNING (Slow Recovery)"
         read -p "Press Enter to exit..."
    fi
else
    log_fail "Service recovered but API is not responding (HTTP $api_check) after 20s"
    read -p "Press Enter to exit..."
    exit 1
fi

echo -e "\n${GREEN}QUALITY TESTS COMPLETE${NC}"
