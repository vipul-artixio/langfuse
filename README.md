# Langfuse — quriousri AskAI tracing

Self-hosted Langfuse (LLM observability) instance. `docker-compose.yml` + `.env` run
the full stack locally for dev. `Dockerfile` / `Dockerfile.worker` are for building the
two application images in Devtron for production — the data services (Postgres,
ClickHouse, Redis, S3) are **not** built from a Dockerfile here; production points at
real managed services instead of the local sidecar containers.

## Devtron setup

Push this directory to a git repo Devtron watches, then create **two** Devtron
applications against it:

| Devtron app | Dockerfile | Container port | Notes |
|---|---|---|---|
| `langfuse-web` | `Dockerfile` | 3000 | Public-facing; put behind your ingress/HTTPS |
| `langfuse-worker` | `Dockerfile.worker` | 3030 | Internal only, no ingress needed |

Both need the **same** environment variables (see `.env.production.example`) — set them
as a shared ConfigMap/Secret in Devtron and attach to both apps, the same way
`docker-compose.yml`'s `&langfuse-worker-env` anchor shares one block between them
locally.

**Health checks** (for Devtron's liveness/readiness probes):
- `langfuse-web`: `GET /api/public/health` on port 3000 → `{"status":"OK"}`
- `langfuse-worker`: no public health route as of `3.202.1` — use a TCP probe on port
  3030, or check the container logs/restart count instead.

**Startup order matters on first boot**: Postgres and ClickHouse migrations run when
`langfuse-web`/`langfuse-worker` start, so those two data stores must already be
reachable before the first deploy.

## What you already have vs. still need

- ✅ **Postgres** — managed. Give Langfuse its own database (e.g. `langfuse`), separate
  from quriousri's `client_db`/`quriousri` databases.
- ✅ **Redis** — managed. Confirm whether it requires TLS (`REDIS_TLS_ENABLED`).
- ✅ **Blob storage** — use a real AWS S3 bucket instead of the local MinIO container.
  Drop `LANGFUSE_S3_*_ENDPOINT` entirely (let the AWS SDK use the standard regional
  endpoint) and set `FORCE_PATH_STYLE=false`. One bucket, three prefixes
  (`events/`, `media/`, `exports/`) mirrors local dev.
- ❌ **ClickHouse** — not yet provisioned. Langfuse v3 hard-requires it (traces/scores
  live there, not Postgres). Two reasonable options:
  1. **ClickHouse Cloud** (recommended to start) — managed, has a free tier, and is
     Langfuse's own documented production path. Fastest to stand up; no cluster
     operations to own. Get `CLICKHOUSE_URL` (HTTPS, port 8443) and
     `CLICKHOUSE_MIGRATION_URL` (native protocol, port 9440) from its connection
     details page, plus a user/password.
  2. **Self-hosted in your k8s cluster** — e.g. the Altinity ClickHouse Operator or
     Bitnami's ClickHouse Helm chart, deployed as its own Devtron "deploy chart" app
     (not a Dockerfile build) with a persistent volume. More ops burden (backups,
     upgrades, single-node-vs-cluster) — worth it mainly if you don't want another
     vendor or have data-residency constraints ClickHouse Cloud can't meet.

  Either way, budget for this before the production cutover — there's no way to run
  Langfuse v3 without it.

## Version upgrades

Both Dockerfiles pin an exact Langfuse version via `ARG LANGFUSE_VERSION`. Bump it in
both files together and check https://github.com/langfuse/langfuse/releases before
crossing a major version boundary (schema migrations run automatically on boot).

## Local dev

Unchanged — see `docker-compose.yml` + `.env`. `docker compose up -d` from this
directory. Local web UI: http://localhost:3010.
