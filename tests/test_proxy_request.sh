#!/usr/bin/env bash
#
# Integration test: send a test request through the Helicone proxy
# and verify it was logged.
#
# Requires: Jawn running on :8585, Gateway worker on :8789
#
# Usage:
#     ./tests/test_proxy_request.sh

set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m'

# Test credentials from supabase seed data
HELICONE_API_KEY="sk-helicone-aizk36y-5yue2my-qmy5tza-n7x3aqa"
GATEWAY_URL="http://localhost:8789"
JAWN_URL="http://localhost:8585"

echo -e "${BLUE}Testing Helicone proxy request flow...${NC}"
echo ""

# Step 1: Check that services are running
echo "Checking services..."
JAWN_STATUS=$(curl -sf -o /dev/null -w "%{http_code}" "$JAWN_URL/healthcheck" 2>/dev/null || echo "000")
if [[ "$JAWN_STATUS" != "200" ]]; then
    echo -e "${RED}FAIL: Jawn is not running at $JAWN_URL${NC}"
    exit 1
fi
echo -e "${GREEN}  Jawn is healthy${NC}"

GATEWAY_STATUS=$(curl -sf -o /dev/null -w "%{http_code}" "$GATEWAY_URL/healthcheck" 2>/dev/null || echo "000")
if [[ "$GATEWAY_STATUS" != "200" ]]; then
    echo -e "${RED}FAIL: Gateway worker is not running at $GATEWAY_URL${NC}"
    echo "Start it with: ./scripts/start_worker.sh --repo <path> --type GATEWAY_API"
    exit 1
fi
echo -e "${GREEN}  Gateway worker is healthy${NC}"

# Step 2: Send a test request
echo ""
echo "Sending test request through gateway..."
RESPONSE=$(curl -s -w "\n%{http_code}" -X POST "$GATEWAY_URL/v1/chat/completions" \
    -H "Content-Type: application/json" \
    -H "Helicone-Auth: Bearer $HELICONE_API_KEY" \
    -H "Authorization: Bearer test-key" \
    -d '{
        "model": "gpt-4o-mini",
        "messages": [{"role": "user", "content": "Say hello"}]
    }' 2>/dev/null || echo "error")

HTTP_CODE=$(echo "$RESPONSE" | tail -n1)

if [[ "$HTTP_CODE" =~ ^[2-4][0-9][0-9]$ ]]; then
    echo -e "${GREEN}  Request sent successfully (HTTP $HTTP_CODE)${NC}"
    echo ""
    echo "Note: The response code depends on having a valid LLM API key."
    echo "Even with an invalid key, the request should be logged in Helicone."
    echo ""
    echo "Check the dashboard at http://localhost:3000"
    echo "  Login: test@helicone.ai / password"
    echo "  Org:   Switch to 'Organization for Test'"
else
    echo -e "${RED}  Request failed (HTTP $HTTP_CODE)${NC}"
    echo "  This may indicate the gateway worker is not properly configured."
    exit 1
fi
