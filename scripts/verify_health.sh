#!/usr/bin/env bash
#
# Verify that all Helicone services are healthy and reachable.
#
# Checks ClickHouse, MinIO, Jawn API, and the Web frontend.
#
# Usage:
#     ./scripts/verify_health.sh
#     ./scripts/verify_health.sh --jawn-port 8585 --web-port 3000

set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

JAWN_PORT="${JAWN_PORT:-8585}"
WEB_PORT="${WEB_PORT:-3000}"
CLICKHOUSE_PORT="${CLICKHOUSE_PORT:-18123}"

while [[ $# -gt 0 ]]; do
    case "$1" in
        --jawn-port)       JAWN_PORT="$2"; shift 2 ;;
        --web-port)        WEB_PORT="$2"; shift 2 ;;
        --clickhouse-port) CLICKHOUSE_PORT="$2"; shift 2 ;;
        *)                 shift ;;
    esac
done

PASS=0
FAIL=0
WARN=0

check_service() {
    local name="$1"
    local url="$2"
    local required="${3:-true}"
    local retries="${4:-3}"
    local delay="${5:-2}"

    for i in $(seq 1 "$retries"); do
        local status
        status=$(curl -sf -o /dev/null -w "%{http_code}" "$url" 2>/dev/null || echo "000")

        if [[ "$status" == "200" ]]; then
            echo -e "  ${GREEN}[PASS]${NC} $name ($url) -- HTTP $status"
            PASS=$((PASS + 1))
            return 0
        fi
        sleep "$delay"
    done

    if [[ "$required" == "true" ]]; then
        echo -e "  ${RED}[FAIL]${NC} $name ($url) -- unreachable"
        FAIL=$((FAIL + 1))
    else
        echo -e "  ${YELLOW}[WARN]${NC} $name ($url) -- unreachable (optional)"
        WARN=$((WARN + 1))
    fi
    return 1
}

echo ""
echo -e "${BLUE}Helicone Health Check${NC}"
echo "=============================="
echo ""

echo "Infrastructure:"
check_service "ClickHouse"  "http://localhost:$CLICKHOUSE_PORT/ping" "true" 5 3
check_service "MinIO"       "http://localhost:9000/minio/health/live" "true" 3 2
check_service "Redis"       "http://localhost:6379" "false" 1 1 || true

echo ""
echo "Application Services:"
check_service "Jawn API"    "http://localhost:$JAWN_PORT/healthcheck" "false" 5 3
check_service "Web UI"      "http://localhost:$WEB_PORT" "false" 3 3

echo ""
echo "=============================="
echo -e "Results: ${GREEN}$PASS passed${NC}, ${RED}$FAIL failed${NC}, ${YELLOW}$WARN warnings${NC}"

if [[ $FAIL -gt 0 ]]; then
    echo ""
    echo -e "${RED}Some required services are not healthy.${NC}"
    echo "Run 'docker ps' to check container status."
    exit 1
fi

echo ""
echo -e "${GREEN}Health check passed.${NC}"
