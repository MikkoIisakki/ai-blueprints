---
name: devops-standards
description: Standard DevOps practices beyond GitOps — dependency management, container hygiene, environment parity, secret rotation, on-call readiness, and operational runbooks.
---

# DevOps Standards

## Dependency Management

Pin all dependencies to exact versions. Track upgrades via Dependabot (or Renovate) and review weekly so they don't accumulate.

```yaml
# .github/dependabot.yml — adapt ecosystems to your stack
version: 2
updates:
  # GitHub Actions versions are universal
  - package-ecosystem: github-actions
    directory: /
    schedule:
      interval: weekly

  # Add per-stack ecosystems below — examples:
  # - package-ecosystem: pip       # Python
  # - package-ecosystem: npm       # Node / TS
  # - package-ecosystem: gomod     # Go
  # - package-ecosystem: docker    # Docker base images
```

Per-stack lockfile expectations:

| Stack | Lockfile / pinning |
|---|---|
| Python | `requirements.txt` produced by `pip-compile`, or `uv.lock` / `poetry.lock` |
| Node / TS | `package-lock.json`, `pnpm-lock.yaml`, or `yarn.lock` committed |
| Go | `go.mod` + `go.sum` committed |
| Containers | Pin base images by digest in production, e.g. `python:3.12-slim@sha256:...` |

Container base images should be scanned in CI:

```yaml
- name: Scan image
  uses: aquasecurity/trivy-action@master
  with:
    image-ref: ghcr.io/${{ github.repository }}/<service>:${{ github.sha }}
    severity: CRITICAL,HIGH
    exit-code: 1
```

---

## Container Hygiene

- **Non-root user** in all Dockerfiles — never run as root inside a container
- **Read-only filesystem** where possible — mount only what needs to be writable
- **Minimal base images** — distroless or `-slim` variants
- **Multi-stage builds** — build stage compiles, prod stage strips dev tooling
- **`.dockerignore`** must exist — exclude `.git`, `tests/`, `.env`, build caches

```dockerfile
# Generic shape — adapt for your stack
FROM <base>-slim AS base
RUN groupadd -r app && useradd -r -g app app
WORKDIR /app
# install deps using your stack's package manager
COPY <manifest-files> ./
RUN <install-deps-command>

FROM base AS prod
COPY --chown=app:app . .
USER app
CMD ["<your-server-command>"]
```

---

## Environment Parity

Dev, CI, and production must run the same stack versions. Divergence causes "works on my machine" failures.

| What | Enforced by |
|---|---|
| Language version | Version file (`.python-version`, `.nvmrc`, `go.mod`) checked in CI |
| Database version | Pinned image in `docker-compose.yml` and matched in CI services |
| Dependency versions | Lockfile committed; CI installs from lockfile |
| OS | All environments use Linux containers — no host-specific behaviour |

Local dev uses the same `docker-compose.yml` as CI services. No "I run Postgres locally on my host" — always Docker.

---

## Secret Rotation

- All credentials rotated on a defined schedule (typical: 90 days for API keys)
- Credentials rotated immediately on any suspected exposure
- Rotation procedure:
  1. Generate new secret in the issuing system
  2. Update `.env` locally; verify the app still works
  3. Update CI / deployment secret store
  4. Deploy and verify
  5. Revoke the old secret

Never store rotation history in Git. Use a password manager or secrets manager.

---

## Log Management

All services log to stdout/stderr — let the container runtime capture. No log files written inside containers.

```yaml
# docker-compose.yml — bound log size to prevent disk fill
services:
  app:
    logging:
      driver: json-file
      options:
        max-size: "50m"
        max-file: "5"
```

For deployed environments, ship logs to an aggregator (Loki, CloudWatch, Datadog, etc.) once debugging volume justifies it. Until then, `docker compose logs -f` is fine.

---

## Operational Runbooks

Runbooks live in `docs/runbooks/`. Each covers a failure scenario with step-by-step recovery.

Required runbooks (create as the system grows):

| Runbook | Scenario |
|---|---|
| `restart-services.md` | Services crashed or unresponsive |
| `failed-migration.md` | Migration applied but schema is wrong |
| `stale-data.md` | Upstream feed silent or producing bad data |
| `restore-db.md` | Database corruption or accidental delete |
| `rotate-secrets.md` | Credential rotation procedure |

Runbook format:
```markdown
# Runbook: <Scenario>

## Symptoms
- What the user/operator observes

## Diagnosis
- How to confirm this is the problem

## Resolution
- Exact steps to fix (commands, not prose)

## Prevention
- What to add/change to prevent recurrence
```

---

## Backup Strategy

- **Local dev** — no formal backup needed
- **Staging / single-server prod** — managed DB with automated daily backups + point-in-time recovery; test restore at least once after setup
- **Multi-tenant prod** — scheduled `pg_dump` (or equivalent) shipped to object storage; verify restore monthly

An untested backup is not a backup. Schedule a periodic restore drill.

---

## Performance Baselines

Establish and track baseline metrics from the start. Sample SLOs (adjust to project):

| Metric | Target | Measure with |
|---|---|---|
| API p95 response | < 200 ms | metrics scrape (Prometheus, Datadog, etc.) |
| Background job duration | within SLA | job duration metric per pipeline |
| Read freshness | within freshness SLO | `last_updated_at` vs current time |
| DB query p99 | < 50 ms | DB-native slow query stats |
| Container startup | < 30 s | `docker compose up` timing |

For Postgres specifically, enable `pg_stat_statements` to track slow queries:
```sql
CREATE EXTENSION IF NOT EXISTS pg_stat_statements;
SELECT query, mean_exec_time, calls
FROM pg_stat_statements
ORDER BY mean_exec_time DESC
LIMIT 20;
```

---

## On-Call Readiness

Even for solo or small-team projects, define a severity model so it is clear what wakes someone up:

| Severity | Examples | Response |
|---|---|---|
| P1 — Outage / data silence | Service down, ingest pipeline silent for > N hours | Fix same day |
| P2 — Degraded | Partial outage, stale data, failing background jobs | Fix within 48h |
| P3 — Cosmetic | Dashboard panel broken, metric label wrong | Fix next sprint |

Alerting (Grafana alerts, PagerDuty, Opsgenie, etc.) should be provisioned as code so the alert rules are versioned and reviewable.
