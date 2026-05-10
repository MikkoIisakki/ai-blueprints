---
name: docker-compose-patterns
description: Docker Compose conventions, healthcheck patterns, network setup, and the single-image multi-role backend pattern.
---

# Docker Compose Patterns

## Core Pattern: One Image, Multiple Roles

The backend is built once and run with different `command:` overrides. API, worker, scheduler — all share the same image.

```yaml
services:
  api:
    build: ./backend
    command: <your-server-command>
    ports:
      - "8000:8000"

  worker:
    build: ./backend
    command: <your-worker-command>

  scheduler:
    build: ./backend
    command: <your-scheduler-command>
```

Why: build once, tag once, promote one immutable artifact through environments. Ensures the worker and the API can never drift in dependencies.

---

## Compose Skeleton

```yaml
services:
  db:
    image: postgres:16-alpine          # pin a specific minor version
    environment:
      POSTGRES_DB: ${DB_NAME}
      POSTGRES_USER: ${DB_USER}
      POSTGRES_PASSWORD: ${DB_PASSWORD}
    volumes:
      - postgres_data:/var/lib/postgresql/data
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U ${DB_USER} -d ${DB_NAME}"]
      interval: 5s
      timeout: 5s
      retries: 10
    networks:
      - back-tier

  api:
    build: ./backend
    command: <your-server-command>
    env_file: .env
    depends_on:
      db:
        condition: service_healthy
    networks:
      - front-tier
      - back-tier

  worker:
    build: ./backend
    command: <your-worker-command>
    env_file: .env
    depends_on:
      db:
        condition: service_healthy
    networks:
      - back-tier

  proxy:
    image: caddy:2-alpine               # any TLS-terminating proxy works
    ports:
      - "80:80"
      - "443:443"
    volumes:
      - ./Caddyfile:/etc/caddy/Caddyfile:ro
      - caddy_data:/data
      - caddy_config:/config
    depends_on:
      - api
    networks:
      - front-tier

volumes:
  postgres_data:
  caddy_data:
  caddy_config:

networks:
  front-tier:
  back-tier:
```

---

## Reverse Proxy (local dev)

```caddyfile
# Local dev — no TLS
:80 {
    handle /api/* {
        reverse_proxy api:8000
    }
}
```

For deployed environments, a domain name + automatic TLS (`example.com { reverse_proxy api:8000 }`) is enough.

---

## Backend Dockerfile (multi-stage)

```dockerfile
# Generic shape — fill in your stack's tooling
FROM <base>-slim AS base
WORKDIR /app
COPY <manifest-files> ./
RUN <install-deps-command>

FROM base AS dev
# Dev: source mounted as volume, hot-reload enabled
CMD ["<your-dev-command-with-reload>"]

FROM base AS prod
COPY . .
CMD ["<your-prod-command>"]
```

---

## Rules

- **Never** use anonymous volumes for persistent data — always named volumes
- Every service that depends on the DB must use `depends_on: condition: service_healthy`
- Secrets only via `.env` — never in `docker-compose.yml` directly
- Use `back-tier` for all service-to-service communication; `front-tier` only for proxy-facing services
- Configuration directories that should never be edited at runtime mount as `:ro`
- Pin all image tags to specific versions (no `:latest`) — pin to digest in production
- Healthchecks on every stateful service (DB, cache, queue)
- Bound log size in service config — see `devops-standards`
