# Copilot Instructions

## Project Overview

This is a self-hosted [n8n](https://n8n.io) workflow automation deployment using Docker Compose. It runs three services: a PostgreSQL 18 database, the n8n application, and an external n8n task runner.

## Stack

- **n8n** `docker.n8n.io/n8nio/n8n:${N8N_VERSION}` — workflow automation UI and engine, exposed on port `5678`
- **PostgreSQL 18.4** — primary database (container: `psql_local`)
- **n8n-runner** `n8nio/runners:${N8N_VERSION}` — external task runner, communicates with n8n over port `5679`

## Key Files

| File | Purpose |
|------|---------|
| `docker-compose.yml` | Defines all three services, volumes, and healthcheck |
| `.env` | All secrets and config values (never commit this) |
| `init-data.sql` | Runs once on fresh DB init to create the non-root Postgres user |

## Environment Variables (`.env`)

```
N8N_VERSION=stable

POSTGRES_USER=          # superuser
POSTGRES_PASSWORD=
POSTGRES_DB=

POSTGRES_NON_ROOT_USER=     # user n8n connects with
POSTGRES_NON_ROOT_PASSWORD=

RUNNERS_AUTH_TOKEN=         # shared secret between n8n and n8n-runner
```

n8n connects to Postgres as `POSTGRES_NON_ROOT_USER`, not the superuser.

## Architecture Notes

- **Startup order**: Postgres must pass its healthcheck (`pg_isready`) before n8n starts. n8n-runner starts after n8n.
- **Volume mounts**:
  - `db_storage` → `/var/lib/postgresql` (PostgreSQL 18+ requires this path, **not** `/var/lib/postgresql/data`)
  - `n8n_storage` → `/home/node/.n8n` (n8n config, credentials, workflows)
- **Service discovery**: All services share the implicit default compose network (`n8n_default`). n8n reaches Postgres via hostname `postgres` (the service name).
- **External runners mode**: n8n is configured with `N8N_RUNNERS_MODE=external`, meaning workflow code executes in the separate `n8n-runner` container, not inside the n8n process. The runner connects to n8n's broker on port `5679`.

## DB Initialization

`init-data.sql` runs **only once**, when the `db_storage` volume is empty. It uses psql's `\getenv` to read env vars at runtime — do not hardcode credentials in this file.

If you need to re-run initialization, wipe the volume:
```sh
docker-compose down -v
docker-compose up -d
```

To add a user to an already-running instance without wiping data:
```sh
docker exec psql_local psql -U postgres -d n8n -c "CREATE USER ... "
```

## Common Operations

```powershell
# Start all services
docker-compose up -d

# Stop and remove containers (preserves volumes)
docker-compose down

# Stop and remove containers AND volumes (wipes DB)
docker-compose down -v

# View logs
docker logs psql_local
docker logs n8n_instance

# Check service health
docker ps --format "table {{.Names}}\t{{.Status}}"
```

## Windows-Specific Notes

- **Do not use `.sh` scripts** for Postgres init — shell scripts require execute permissions that Windows cannot set. Use `.sql` files in `/docker-entrypoint-initdb.d/` instead.
- Init SQL files use `\getenv` for environment variable interpolation (requires PostgreSQL 16+).
