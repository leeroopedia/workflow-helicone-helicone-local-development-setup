#!/usr/bin/env bash
#
# Run ClickHouse database migrations for Helicone.
#
# Sets up a Python virtual environment if needed, installs
# dependencies, and runs the ch_hcone.py migration tool.
#
# Usage:
#     ./scripts/run_migrations.sh --repo /path/to/helicone

set -euo pipefail

BLUE='\033[0;34m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

log_info()  { echo -e "${BLUE}[INFO]${NC}  $*"; }
log_ok()    { echo -e "${GREEN}[OK]${NC}    $*"; }
log_warn()  { echo -e "${YELLOW}[WARN]${NC}  $*"; }
log_error() { echo -e "${RED}[ERROR]${NC} $*"; }

HELICONE_REPO=""
CLICKHOUSE_URL="http://localhost:18123"

while [[ $# -gt 0 ]]; do
    case "$1" in
        --repo)           HELICONE_REPO="$2"; shift 2 ;;
        --clickhouse-url) CLICKHOUSE_URL="$2"; shift 2 ;;
        *)                shift ;;
    esac
done

if [[ -z "$HELICONE_REPO" ]]; then
    echo "Usage: $0 --repo /path/to/helicone [--clickhouse-url URL]"
    exit 1
fi

MIGRATION_SCRIPT="$HELICONE_REPO/clickhouse/ch_hcone.py"

if [[ ! -f "$MIGRATION_SCRIPT" ]]; then
    log_error "ClickHouse migration script not found: $MIGRATION_SCRIPT"
    exit 1
fi

# Check that ClickHouse is reachable
log_info "Checking ClickHouse connectivity at $CLICKHOUSE_URL..."
RETRIES=10
for i in $(seq 1 $RETRIES); do
    if curl -sf "$CLICKHOUSE_URL/ping" >/dev/null 2>&1; then
        log_ok "ClickHouse is reachable."
        break
    fi
    if [[ $i -eq $RETRIES ]]; then
        log_error "ClickHouse not reachable at $CLICKHOUSE_URL after $RETRIES attempts."
        exit 1
    fi
    sleep 3
done

# Set up Python virtual environment if needed
VENV_DIR="$HELICONE_REPO/.venv-migrations"
if [[ ! -d "$VENV_DIR" ]]; then
    log_info "Creating Python virtual environment..."
    python3 -m venv "$VENV_DIR"
fi

log_info "Installing Python dependencies..."
"$VENV_DIR/bin/pip" install -q tabulate yarl

# Run migrations
log_info "Running ClickHouse migrations..."
"$VENV_DIR/bin/python3" "$MIGRATION_SCRIPT" \
    --upgrade \
    --skip-confirmation \
    --no-password \
    --url "$CLICKHOUSE_URL"

log_ok "ClickHouse migrations completed."

# Note about Supabase/PostgreSQL migrations
log_info "PostgreSQL migrations are handled automatically by the migrations"
log_info "Docker service (Flyway) or by 'supabase start' if using the CLI."
