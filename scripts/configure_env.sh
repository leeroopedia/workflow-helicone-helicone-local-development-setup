#!/usr/bin/env bash
#
# Configure environment files for Helicone local development.
#
# Copies .env.example files to .env and prints reminders about
# updating Supabase keys if using the Supabase CLI directly.
#
# Usage:
#     ./scripts/configure_env.sh --repo /path/to/helicone

set -euo pipefail

BLUE='\033[0;34m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

log_info()  { echo -e "${BLUE}[INFO]${NC}  $*"; }
log_ok()    { echo -e "${GREEN}[OK]${NC}    $*"; }
log_warn()  { echo -e "${YELLOW}[WARN]${NC}  $*"; }

HELICONE_REPO=""

while [[ $# -gt 0 ]]; do
    case "$1" in
        --repo) HELICONE_REPO="$2"; shift 2 ;;
        *)      shift ;;
    esac
done

if [[ -z "$HELICONE_REPO" ]]; then
    echo "Usage: $0 --repo /path/to/helicone"
    exit 1
fi

# --- Root .env ---
if [[ -f "$HELICONE_REPO/.env" ]]; then
    log_warn "Root .env already exists, skipping."
else
    if [[ -f "$HELICONE_REPO/.env.example" ]]; then
        cp "$HELICONE_REPO/.env.example" "$HELICONE_REPO/.env"
        log_ok "Created root .env from .env.example"
    else
        log_warn "No .env.example found at repository root."
    fi
fi

# --- Web .env (better-auth variant) ---
if [[ -f "$HELICONE_REPO/web/.env.better-auth" ]]; then
    log_warn "web/.env.better-auth already exists, skipping."
else
    if [[ -f "$HELICONE_REPO/web/.env.example.better-auth" ]]; then
        cp "$HELICONE_REPO/web/.env.example.better-auth" "$HELICONE_REPO/web/.env.better-auth"
        log_ok "Created web/.env.better-auth from example"
    elif [[ -f "$HELICONE_REPO/web/.env.example" ]]; then
        cp "$HELICONE_REPO/web/.env.example" "$HELICONE_REPO/web/.env.better-auth"
        log_ok "Created web/.env.better-auth from .env.example"
    else
        log_warn "No web .env example found."
    fi
fi

# --- Jawn .env ---
if [[ -f "$HELICONE_REPO/valhalla/jawn/.env" ]]; then
    log_warn "valhalla/jawn/.env already exists, skipping."
else
    if [[ -f "$HELICONE_REPO/valhalla/jawn/.env.example.better-auth" ]]; then
        cp "$HELICONE_REPO/valhalla/jawn/.env.example.better-auth" "$HELICONE_REPO/valhalla/jawn/.env"
        log_ok "Created valhalla/jawn/.env from .env.example.better-auth"
    elif [[ -f "$HELICONE_REPO/valhalla/jawn/.env.example" ]]; then
        cp "$HELICONE_REPO/valhalla/jawn/.env.example" "$HELICONE_REPO/valhalla/jawn/.env"
        log_ok "Created valhalla/jawn/.env from .env.example"
    else
        log_warn "No Jawn .env example found."
    fi
fi

# --- Docker .env ---
if [[ -f "$HELICONE_REPO/docker/.env" ]]; then
    log_warn "docker/.env already exists, skipping."
else
    if [[ -f "$HELICONE_REPO/docker/.env.example" ]]; then
        cp "$HELICONE_REPO/docker/.env.example" "$HELICONE_REPO/docker/.env"
        log_ok "Created docker/.env from .env.example"
    else
        log_warn "No docker/.env.example found."
    fi
fi

echo ""
log_info "Environment files configured."
log_info "If using Supabase CLI directly, run 'supabase start' and update"
log_info ".env files with the printed Anon Key and Service Key."
