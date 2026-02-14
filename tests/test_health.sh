#!/usr/bin/env bash
#
# Integration test: verify Helicone service health endpoints.
#
# Runs the same checks as verify_health.sh but exits with nonzero
# status on any failure, suitable for CI pipelines.
#
# Usage:
#     ./tests/test_health.sh

set -euo pipefail

PASS=0
FAIL=0

assert_http_200() {
    local name="$1"
    local url="$2"
    local retries="${3:-3}"
    local delay="${4:-2}"

    for i in $(seq 1 "$retries"); do
        local status
        status=$(curl -sf -o /dev/null -w "%{http_code}" "$url" 2>/dev/null || echo "000")
        if [[ "$status" == "200" ]]; then
            echo "PASS: $name ($url)"
            PASS=$((PASS + 1))
            return 0
        fi
        sleep "$delay"
    done

    echo "FAIL: $name ($url) -- expected HTTP 200"
    FAIL=$((FAIL + 1))
    return 1
}

echo "Running Helicone health integration tests..."
echo ""

# Infrastructure
assert_http_200 "ClickHouse ping" "http://localhost:18123/ping" 5 3 || true
assert_http_200 "MinIO health" "http://localhost:9000/minio/health/live" 3 2 || true

# Application
assert_http_200 "Jawn healthcheck" "http://localhost:8585/healthcheck" 5 3 || true
assert_http_200 "Web frontend" "http://localhost:3000" 3 3 || true

echo ""
echo "Results: $PASS passed, $FAIL failed"

if [[ $FAIL -gt 0 ]]; then
    exit 1
fi
