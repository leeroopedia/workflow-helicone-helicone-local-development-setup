# Helicone Local Architecture

## Data Flow

```
┌─────────────┐     ┌─────────────────┐     ┌─────────────────┐
│   Client    │────>│  Gateway Worker │────>│   LLM Provider  │
│  (curl)     │     │   (port 8789)   │     │ (OpenAI, etc.)  │
└─────────────┘     └────────┬────────┘     └─────────────────┘
                             │
                             │ Logs request/response
                             v
                    ┌─────────────────┐
                    │      Jawn       │
                    │  (port 8585)    │
                    └────────┬────────┘
                             │
              ┌──────────────┼──────────────┐
              v              v              v
        ┌──────────┐  ┌───────────┐  ┌──────────┐
        │ Postgres │  │ClickHouse │  │  MinIO   │
        │ (54388)  │  │ (18123)   │  │  (9000)  │
        └──────────┘  └───────────┘  └──────────┘
                             │
                             v
                    ┌─────────────────┐
                    │   Web (Next.js) │
                    │   (port 3000)   │
                    └─────────────────┘
```

## Service Descriptions

### Infrastructure (Docker Compose)

| Service | Image | Port(s) | Purpose |
|---------|-------|---------|---------|
| PostgreSQL | postgres:17.4 | 54388 | Application data (users, orgs, API keys) |
| ClickHouse | clickhouse-server:24.3 | 18123, 19000 | Analytics and time-series request data |
| MinIO | minio/minio | 9000, 9001 | S3-compatible object storage for request/response bodies |
| Redis | redis:8.0.2-alpine | 6379 | Caching and rate limiting |
| MailHog | mailhog/mailhog | 1025, 8025 | Email testing (SMTP capture) |
| Migrations | Custom (Flyway) | N/A | Applies PostgreSQL + ClickHouse schema migrations |

### Application Services (Bare-metal)

| Service | Framework | Port | Purpose |
|---------|-----------|------|---------|
| Jawn | Express.js + TSOA | 8585 | Backend API, log processing, data management |
| Web | Next.js 14 | 3000 | Dashboard UI, request viewer, analytics |

### Worker Proxies (Wrangler / Docker)

| Worker Type | Port | Purpose |
|-------------|------|---------|
| OPENAI_PROXY | 8787 | OpenAI-specific proxy |
| HELICONE_API | 8788 | Helicone API worker |
| GATEWAY_API | 8789 | Generic gateway (any provider via `Helicone-Target-Url`) |
| ANTHROPIC_PROXY | 8790 | Anthropic-specific proxy |
| GENERATE_API | 8791 | Generate API worker |
| AI_GATEWAY_API | 8793 | Unified routing with billing |

## Docker Compose Profiles

The `docker-compose.yml` uses profiles to start different subsets of services:

| Profile | Services Included |
|---------|-------------------|
| *(default)* | PostgreSQL, ClickHouse, MinIO, Redis, MailHog, Migrations |
| `include-helicone` | Default + Jawn + Web (containerized) |
| `dev` | Default + Jawn-dev + Web-dev (with hot reload volumes) |
| `workers` | Default + All worker containers |
| `kafka` | Default + Zookeeper + Kafka (experimental) |

## Database Architecture

### PostgreSQL (via Supabase/Flyway)

Stores application data:
- Users and authentication
- Organizations and API keys
- Prompt templates
- Experiment configurations

Migrations managed by Flyway (Docker) or Supabase CLI.

### ClickHouse

Stores analytics/observability data:
- `request_response_rmt` - Main request/response log table (ReplacingMergeTree)
- Materialized views for aggregation
- Cost calculation data

Migrations managed by `ch_hcone.py` Python script.

### MinIO

S3-compatible storage for:
- `request-response-storage` - Full request/response body content
- `prompt-body-storage` - Prompt template bodies
- `hql-store` - HQL query storage
