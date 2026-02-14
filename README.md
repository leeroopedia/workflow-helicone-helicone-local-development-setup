# Helicone Local Development Setup

> Automated setup scripts for running the complete Helicone LLM observability platform locally with Docker infrastructure and bare-metal application services.

## Overview

### What is this?

This repository provides a set of scripts that automate setting up a local development environment for [Helicone](https://github.com/Helicone/helicone), an open-source LLM observability platform. Instead of manually running a dozen commands across multiple terminals, you run a single orchestrator script that handles everything from prerequisite checks to health verification.

### Why use this?

Setting up Helicone locally requires coordinating multiple infrastructure services (PostgreSQL, ClickHouse, MinIO, Redis), running database migrations, configuring environment files, and starting application services in the right order. This process involves ~20 manual steps across different tools and directories. These scripts reduce that to a single command while preserving the flexibility to run individual steps when needed.

### When to use this?

- **Onboarding**: First-time setup of a Helicone development environment
- **Fresh start**: Rebuilding the environment after a clean or branch switch
- **CI/CD**: Automated environment provisioning for integration testing
- **Contributor setup**: Getting new contributors productive quickly

**Example use cases:**
- Set up a complete Helicone dev environment from a fresh clone
- Verify all services are healthy after infrastructure changes
- Start only the infrastructure layer when working on frontend features
- Run health checks against an existing local deployment

---

## Quick Start

### Prerequisites

- Docker with at least 8GB memory allocated
- Node.js 20+ (install via [NVM](https://github.com/nvm-sh/nvm))
- Yarn (`npm install -g yarn`)
- Python 3 with `tabulate` and `yarl` packages
- Git

### Installation

```bash
git clone https://github.com/leeroopedia/workflow-helicone-helicone-local-development-setup.git
cd workflow-helicone-helicone-local-development-setup
chmod +x scripts/*.sh tests/*.sh
```

### Basic Usage

```bash
# Clone Helicone if you haven't already
git clone https://github.com/Helicone/helicone.git ~/code/helicone

# Run the full setup
./scripts/setup.sh --repo ~/code/helicone
```

This will:
1. Check all prerequisites are installed
2. Copy `.env.example` files to `.env`
3. Start Docker infrastructure (PostgreSQL, ClickHouse, MinIO, Redis)
4. Run ClickHouse database migrations
5. Install dependencies and start Jawn + Web in background
6. Verify all services are healthy

After completion, open http://localhost:3000 and log in with `test@helicone.ai` / `password`.

---

## Project Structure

```
workflow-helicone-helicone-local-development-setup/
├── README.md
├── .gitignore
├── scripts/                      # Executable setup scripts
│   ├── setup.sh                  # Main orchestrator (runs all steps)
│   ├── check_prerequisites.sh    # Step 1: Verify system dependencies
│   ├── configure_env.sh          # Step 2: Copy and configure .env files
│   ├── start_infrastructure.sh   # Step 3: Docker Compose startup
│   ├── run_migrations.sh         # Step 4: ClickHouse schema migrations
│   ├── start_services.sh         # Step 5: Jawn + Web bare-metal startup
│   ├── stop_services.sh          # Stop bare-metal services
│   ├── start_worker.sh           # Start a specific worker proxy
│   └── verify_health.sh          # Step 6: Health check all services
├── config/                       # Configuration references
│   ├── env-templates/            # Example .env files for reference
│   │   ├── root.env.example
│   │   └── docker.env.example
│   └── docker/
│       └── service-ports.yaml    # Port assignment reference
├── tests/                        # Integration tests
│   ├── test_health.sh            # Service health assertions
│   └── test_proxy_request.sh     # End-to-end proxy test
└── docs/                         # Additional documentation
    ├── architecture.md           # Data flow and service diagrams
    └── troubleshooting.md        # Common issues and solutions
```

**Why this structure?** This is a DevOps automation toolkit, not an application. The scripts are organized by workflow step, with configuration templates and documentation separated into their own directories. Each script is self-contained and can be run independently, while `setup.sh` orchestrates the full sequence.

---

## Configuration

### Docker Compose Profiles

The setup supports different profiles depending on your development needs:

| Profile | What it starts | When to use |
|---------|---------------|-------------|
| `infra` (default) | PostgreSQL, ClickHouse, MinIO, Redis, MailHog | Frontend/backend dev with bare-metal services |
| `helicone` | Infra + Jawn + Web (containerized) | Quick demo or testing without bare-metal |
| `dev` | Infra + Jawn-dev + Web-dev (hot reload) | Full Docker-based development |
| `all` | Everything including workers + Kafka | Complete platform testing |

### Key Environment Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `JAWN_PORT` | `8585` | Jawn backend API port |
| `DATABASE_URL` | `postgresql://postgres:testpassword@localhost:54388/helicone_test` | PostgreSQL connection |
| `CLICKHOUSE_HOST` | `http://localhost:18123` | ClickHouse HTTP endpoint |
| `S3_ACCESS_KEY` | `minioadmin` | MinIO access key |
| `S3_SECRET_KEY` | `minioadmin` | MinIO secret key |
| `BETTER_AUTH_SECRET` | (from example) | Authentication secret |

### Service Ports

| Service | Port | Health Check |
|---------|------|-------------|
| PostgreSQL | 54388 | `pg_isready` |
| ClickHouse | 18123 (HTTP), 19000 (native) | `GET /ping` |
| MinIO | 9000 (API), 9001 (console) | `GET /minio/health/live` |
| Redis | 6379 | `redis-cli ping` |
| MailHog | 1025 (SMTP), 8025 (web) | Web UI |
| Jawn API | 8585 | `GET /healthcheck` |
| Web Dashboard | 3000 | HTTP 200 |

---

## Detailed Usage

### Step-by-Step Guide

You can run each step individually:

```bash
# 1. Check prerequisites
./scripts/check_prerequisites.sh

# 2. Configure environment files
./scripts/configure_env.sh --repo ~/code/helicone

# 3. Start infrastructure
./scripts/start_infrastructure.sh --repo ~/code/helicone --profile infra

# 4. Run ClickHouse migrations
./scripts/run_migrations.sh --repo ~/code/helicone

# 5. Start application services
./scripts/start_services.sh --repo ~/code/helicone

# 6. Verify everything is healthy
./scripts/verify_health.sh
```

### Starting Worker Proxies

Workers are optional and only needed for proxy development:

```bash
# Start the generic gateway (most common for testing)
./scripts/start_worker.sh --repo ~/code/helicone --type GATEWAY_API

# Start OpenAI-specific proxy
./scripts/start_worker.sh --repo ~/code/helicone --type OPENAI_PROXY
```

### Sending a Test Request

Once services are running, test the full flow:

```bash
curl -X POST "http://localhost:8789/v1/chat/completions" \
  -H "Content-Type: application/json" \
  -H "Helicone-Auth: Bearer sk-helicone-aizk36y-5yue2my-qmy5tza-n7x3aqa" \
  -H "Authorization: Bearer YOUR_OPENAI_KEY" \
  -d '{
    "model": "gpt-4o-mini",
    "messages": [{"role": "user", "content": "Hello"}]
  }'
```

Then check the dashboard at http://localhost:3000 (switch to "Organization for Test").

### Skipping Steps

```bash
# Infrastructure only (no bare-metal services)
./scripts/setup.sh --repo ~/code/helicone --skip-services

# Skip prerequisites if already verified
./scripts/setup.sh --repo ~/code/helicone --skip-prereqs

# Skip migrations if database is already set up
./scripts/setup.sh --repo ~/code/helicone --skip-migrations
```

### Stopping Services

```bash
# Stop bare-metal services
./scripts/stop_services.sh --log-dir ~/code/helicone/.helicone-logs

# Stop Docker infrastructure
cd ~/code/helicone/docker && docker compose down

# Stop everything and remove volumes (fresh start)
cd ~/code/helicone/docker && docker compose down -v
```

---

## Testing

### Health Checks

```bash
# Interactive health check with colored output
./scripts/verify_health.sh

# CI-friendly test (exits nonzero on failure)
./tests/test_health.sh
```

### End-to-End Proxy Test

```bash
# Requires Jawn + Gateway worker running
./tests/test_proxy_request.sh
```

---

## Test Credentials

From the Supabase seed data (local development only):

| User | Email | Password | API Key |
|------|-------|----------|---------|
| Test | test@helicone.ai | password | `sk-helicone-aizk36y-5yue2my-qmy5tza-n7x3aqa` |
| Admin | admin@helicone.ai | password | `sk-helicone-zk6xu4a-kluegtq-sbljk7q-drnixzi` |

After logging in, switch to **"Organization for Test"** in the org selector to see test requests.

---

## References

- [Helicone Repository](https://github.com/Helicone/helicone)
- [Helicone Documentation](https://docs.helicone.ai)
- [Docker Self-Deploy Guide](https://docs.helicone.ai/getting-started/self-deploy-docker)
- [Architecture Diagram](docs/architecture.md)
- [Troubleshooting Guide](docs/troubleshooting.md)

---

## License

This project is provided as a workflow reference for the Helicone platform. See the [Helicone repository](https://github.com/Helicone/helicone) for licensing details.
