#!/bin/bash
# scripts/show-database-content.sh
# Displays the first 5 records from each microservice database

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m'

BASE_URL="http://localhost:8080"
LIMIT=5

echo -e "\n${YELLOW}═══════════════════════════════════════════════════════════════════${NC}"
echo -e "${YELLOW}   📊 BetterCallMusic Database Inspector (Limit: $LIMIT)${NC}"
echo -e "${YELLOW}═══════════════════════════════════════════════════════════════════${NC}"

# Function to fetch and display data
show_data() {
    SERVICE_NAME=$1
    ENDPOINT=$2
    FIELDS=$3 # jq filter fields e.g., ".id, .titolo"

    echo -e "\n${BLUE}💿 $SERVICE_NAME Service Data${NC}"
    echo "Endpoint: $ENDPOINT"
    
    RESPONSE=$(curl -s "$BASE_URL$ENDPOINT")
    
    # Check if empty or error
    if [[ -z "$RESPONSE" ]] || [[ "$RESPONSE" == *"error"* ]]; then
        echo -e "${YELLOW}No data or error fetching data.${NC}"
        return
    fi
    
    # Check if jq is installed
    if command -v jq &> /dev/null; then
        echo "----------------------------------------------------------------"
        echo "$RESPONSE" | jq -r ".[0:$LIMIT] | .[] | $FIELDS" 2>/dev/null || echo "Error parsing JSON"
        echo "----------------------------------------------------------------"
    else
        # Fallback to python
        echo "----------------------------------------------------------------"
        echo "$RESPONSE" | python3 -c "import sys, json; data=json.load(sys.stdin); print(json.dumps(data[:$LIMIT], indent=2))" 2>/dev/null
        echo "----------------------------------------------------------------"
    fi
}

# 1. Albums
show_data "Album" "/album/album" "\"ID: \" + (.id|tostring) + \" | Title: \" + .titolo + \" | Artist: \" + .artista"

# 2. Recensioni
show_data "Recensioni" "/recensioni/recensioni" "\"ID: \" + (.id|tostring) + \" | Reviewer: \" + .recensore + \" | Summary: \" + .sunto"

# 3. Connessioni
show_data "Connessioni" "/connessioni/connessioni" "\"User: \" + .utente + \" -> Role: \" + .ruolo + \" | Type: \" + .tipo"

echo -e "\n${GREEN}Done.${NC}"

read -p "Press Enter to exit..."
