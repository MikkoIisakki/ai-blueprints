---
name: observability
description: Logging standards, health check design, pipeline staleness detection, and what "the system is healthy" means for each component. For architect and devops use.
---

# Observability

Observability is the property that a running system tells you what it is doing without you having to attach a debugger. Three signals matter: **logs**, **metrics**, **traces**. The first two are non-negotiable; tracing is added when distributed call patterns warrant it.

---

## What "Healthy" Means Per Component

Define this explicitly per component during design. Generic shape:

| Component | Healthy when | Unhealthy signal |
|---|---|---|
| **API** | Responds to `/v1/health/ready` in < 500 ms | Dependency unreachable, response > 2 s |
| **Scheduler** | Jobs published within SLA of scheduled time | No jobs published for > 1 h during expected operating window |
| **Worker** | Processes jobs with bounded lag | Queue grows; no completions in > 1 h |
| **Ingestion** | A run record written with `status=success` within freshness SLO | `status=failed` or no run record for the expected window |
| **Database** | Driver healthcheck passes; query latency < 50 ms | Connection refused; slow queries |
| **Data freshness** | Read projections updated within freshness SLO | Stale `last_updated_at` |

Document the actual values in `docs/architecture/nfr-matrix.md`.

---

## Logging Standards

Use structured (JSON) logging in all services. Never use `print()` for diagnostic output.

```
# Standard fields in every log record
{
  "timestamp": "2026-04-07T10:00:00Z",   # ISO 8601 UTC
  "level": "INFO",                       # DEBUG / INFO / WARNING / ERROR / CRITICAL
  "service": "worker",                   # service name
  "module": "ingestion.<source>",        # module / package path
  "event": "ingest_complete",            # snake_case event name
  "duration_ms": 430,
  # ...domain context fields (entity ids, counts, etc.)
}
```

**Log levels**:
- `DEBUG` — per-record detail, internals (off in production by default)
- `INFO` — job started/completed, rows written, materialisations done
- `WARNING` — recoverable issues: missing field, rate limit approaching, stale data detected
- `ERROR` — operation failed for a specific input, unexpected upstream response
- `CRITICAL` — total pipeline failure, dependency unreachable, scheduler crashed

**Never log**: API keys, passwords, personal data, full upstream payloads (those go in a `raw_*_snapshot` table for auditability if at all).

---

## Pipeline Staleness Detection

For data-pipeline systems, the most useful health signal is "is the data fresh?" Surface this in your dashboards.

```sql
-- Generic shape: entities with no fresh data
SELECT entity_id, MAX(updated_at) AS last_seen
FROM <projection_table>
WHERE active = TRUE
GROUP BY entity_id
HAVING MAX(updated_at) < NOW() - INTERVAL '<your-freshness-SLO>'
ORDER BY last_seen ASC NULLS FIRST;

-- Recent ingest run failures
SELECT source, started_at, status, error_message
FROM ingest_run
WHERE started_at > NOW() - INTERVAL '24 hours'
  AND status = 'failed'
ORDER BY started_at DESC;
```

---

## Health Check Endpoints

```
GET /v1/health         <- liveness: is the process running?
                          200 always while alive
                          body: {"status": "ok"}

GET /v1/health/ready   <- readiness: are dependencies usable?
                          200 if DB reachable + freshness within SLO
                          503 if a critical dependency is down
                          body: {"status": "...", "checks": {...}}
```

Sample readiness body:

```json
{
  "status": "degraded",
  "checks": {
    "database": "ok",
    "last_ingest_at": "2026-04-06T17:30:00Z",
    "stale_entities": 3
  }
}
```

Liveness must NEVER fail because of a downstream dependency — that causes restart storms. Liveness is "process alive". Readiness is "can serve traffic right now".

---

## Run-history Table

Background workflows should record their own runs in a small operational table — this is the single source of truth for "did the job actually run?":

```sql
CREATE TABLE ingest_run (
    id               BIGSERIAL PRIMARY KEY,
    source           TEXT NOT NULL,
    job_type         TEXT NOT NULL,
    started_at       TIMESTAMPTZ NOT NULL,
    finished_at      TIMESTAMPTZ,
    status           TEXT NOT NULL DEFAULT 'running',  -- 'running' | 'success' | 'partial' | 'failed'
    items_attempted  INT,
    items_succeeded  INT,
    items_failed     INT,
    error_message    TEXT,
    created_at       TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
```

This table feeds dashboards, freshness alerts, and post-mortem queries.

---

## Alert Rules

Configure infra-level alerts in your dashboard / alerting tool (provisioned as code — see `gitops`):

| Alert | Query (conceptual) | Threshold |
|---|---|---|
| Stale data | Count entities with last update outside SLO | > 0 after the expected refresh time |
| Failed run | Count failed runs in last 24h | > 0 |
| Missing materialisations | Count expected projections that are absent | > 0 after the materialisation window |
| API slow | Readiness endpoint response time | > 1000 ms |
| Error budget burn | Error rate over rolling window | > burn-rate threshold |

Tune thresholds so they alert on real problems and not on noise — see `risk-management` for risk-driven alert design.
