# Troubleshooting Guide

## Common Issues

### Docker: Services fail to start

**Symptom:** `docker compose up` fails or containers crash-loop.

**Solutions:**
1. Ensure Docker has at least 8GB memory allocated (Docker Desktop > Settings > Resources)
2. Check for port conflicts: `lsof -i :18123` (ClickHouse), `lsof -i :9000` (MinIO)
3. Clean up old volumes: `docker compose down -v` then start again
4. Check Docker logs: `docker logs helicone-clickhouse`

### ClickHouse: Migrations fail

**Symptom:** `ch_hcone.py` errors out or cannot connect.

**Solutions:**
1. Verify ClickHouse is running: `curl http://localhost:18123/ping` (expect `Ok.`)
2. Ensure Python packages are installed: `pip install tabulate yarl`
3. Check the migration URL: `python3 clickhouse/ch_hcone.py --upgrade --url http://localhost:18123 --no-password --skip-confirmation`

### Web: Page won't load at localhost:3000

**Symptom:** Browser shows connection refused or blank page.

**Solutions:**
1. Check that Next.js is running: look for the yarn process
2. Verify the correct dev command: `yarn dev:local -p 3000` or `yarn dev:better-auth`
3. Check for build errors in the terminal output
4. Ensure dependencies are installed: `cd web && yarn install`

### Jawn: Healthcheck returns error

**Symptom:** `curl localhost:8585/healthcheck` fails.

**Solutions:**
1. Check Jawn terminal for startup errors
2. Verify `.env` file exists in `valhalla/jawn/`
3. Ensure PostgreSQL is running: `docker ps | grep postgres`
4. Check database connection string in `.env`

### Requests not appearing in dashboard

**Symptom:** You send requests through the proxy but don't see them in the UI.

**Solutions:**
1. **Switch organization**: Click the org selector (top-left) and choose "Organization for Test"
2. The default "My Organization" shows demo/preview data, not real requests
3. Verify the Helicone API key matches the org: `sk-helicone-aizk36y-5yue2my-qmy5tza-n7x3aqa`
4. Check Jawn logs for processing errors

### Worker proxy: Connection refused

**Symptom:** `curl localhost:8789/...` fails.

**Solutions:**
1. Ensure wrangler is installed: `npm install -g wrangler`
2. Start the worker: `cd worker && npx wrangler dev --var WORKER_TYPE:GATEWAY_API --port 8789`
3. Ensure Jawn is running (workers forward logs to Jawn)
4. Check worker terminal for errors

### Supabase: Cannot start or missing keys

**Symptom:** `supabase start` fails or API keys are missing.

**Solutions:**
1. Install Supabase CLI: `npx supabase start`
2. Exclude unnecessary services for faster startup:
   ```bash
   npx supabase start -x realtime,storage-api,imgproxy,mailpit,edge-runtime,logflare,vector,supavisor
   ```
3. Copy the Anon Key and Service Key from the output into your `.env` files
4. If using Docker Compose (not Supabase CLI), the Flyway migrations service handles PostgreSQL setup

### Port already in use

**Symptom:** Service fails to bind to its port.

**Solution:**
```bash
# Find what's using the port
lsof -i :8585

# Kill the process
kill -9 <PID>

# Or use a different port
PORT=8586 yarn dev
```

## Test Credentials

| User | Email | Password | Helicone API Key | Organization |
|------|-------|----------|------------------|--------------|
| Test | test@helicone.ai | password | `sk-helicone-aizk36y-5yue2my-qmy5tza-n7x3aqa` | Organization for Test |
| Admin | admin@helicone.ai | password | `sk-helicone-zk6xu4a-kluegtq-sbljk7q-drnixzi` | Admin |

## Resetting the Environment

To start fresh:

```bash
# Stop all Docker services and remove volumes
cd docker
docker compose --profile include-helicone --profile workers down -v

# Remove generated files
rm -rf .venv-migrations .helicone-logs

# Remove environment files (to recreate from examples)
rm -f .env web/.env.better-auth valhalla/jawn/.env docker/.env

# Start over
./scripts/setup.sh --repo /path/to/helicone
```
