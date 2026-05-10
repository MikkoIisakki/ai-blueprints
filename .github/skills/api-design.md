---
name: api-design
description: REST API design conventions, versioning strategy, OpenAPI structure, error response format, and pagination contracts. For architect use.
---

# API Design

## Conventions

- **Version prefix**: `/v1/` on all endpoints from day one — never break clients by changing unversioned paths
- **Resource naming**: plural nouns, lowercase, hyphen-separated (`/v1/orders`, not `/v1/orderItems`)
- **HTTP verbs**: GET (read), POST (create), PUT (full replace), PATCH (partial update), DELETE (deactivate)
- **Response format**: always JSON, always wrapped in a consistent envelope

## Response Envelope

All responses use a consistent structure:

```json
// Success — list
{
  "data": [...],
  "meta": {
    "total": 150,
    "limit": 20,
    "offset": 0
  }
}

// Success — single item
{
  "data": { ... }
}

// Error
{
  "error": {
    "code": "RESOURCE_NOT_FOUND",
    "message": "Resource 'abc-123' not found",
    "details": {}
  }
}
```

## Pagination

All list endpoints support `limit` and `offset`:

```
GET /v1/resources?limit=20&offset=0
GET /v1/resources?limit=10&offset=20&status=active
```

Default `limit`: 20. Max `limit`: 100. Always return `meta.total` so clients can paginate.

## Error Codes

Use machine-readable `code` strings alongside HTTP status codes:

| HTTP Status | Code | When |
|---|---|---|
| 400 | `INVALID_PARAMETER` | Bad query param type or value |
| 400 | `MISSING_PARAMETER` | Required param absent |
| 401 | `UNAUTHENTICATED` | No or invalid credentials |
| 403 | `FORBIDDEN` | Authenticated but not authorized for resource |
| 404 | `RESOURCE_NOT_FOUND` | Resource does not exist |
| 409 | `CONFLICT` | State conflict (e.g. duplicate key, version mismatch) |
| 422 | `VALIDATION_ERROR` | Request body fails validation |
| 429 | `RATE_LIMITED` | Client exceeded rate limit |
| 500 | `INTERNAL_ERROR` | Unexpected server error |
| 503 | `SERVICE_UNAVAILABLE` | Downstream dependency failed |

Document the full code list in `docs/api/error-codes.md`. Clients depend on stable codes — never repurpose one.

## Endpoint Catalogue

Document the full endpoint surface in `docs/api/endpoints.md`. Group by resource:

```
GET    /v1/<resources>                 List (filterable + paginated)
POST   /v1/<resources>                 Create
GET    /v1/<resources>/{id}            Detail
PUT    /v1/<resources>/{id}            Replace
PATCH  /v1/<resources>/{id}            Partial update
DELETE /v1/<resources>/{id}            Deactivate (prefer soft-delete)
```

### System endpoints (always present)

```
GET  /v1/health                        Liveness: returns 200 if app is running
GET  /v1/health/ready                  Readiness: returns 200 if dependencies are reachable
GET  /v1/version                       Build SHA + version string
```

See `observability` skill for healthcheck design.

## OpenAPI

Whatever framework you use, OpenAPI must be generated and kept in sync with the implementation:

- Every endpoint has a `summary` and `description`
- All response models have field descriptions
- Error responses documented per endpoint
- Tags group endpoints by resource

Treat the OpenAPI spec as part of the API contract — breaking changes require a new version prefix.

## Query Parameter Conventions

| Pattern | Example | Notes |
|---|---|---|
| Filter | `?status=active` | Exact match, optional |
| Multi-value filter | `?tag=red&tag=blue` | List query param |
| Date range | `?from=2024-01-01&to=2024-03-01` | ISO 8601 dates |
| Numeric range | `?min_score=25&max_score=100` | Inclusive bounds |
| Sorting | `?sort=created_at&order=desc` | Default sort documented per endpoint |
| Pagination | `?limit=20&offset=0` | Always supported on list endpoints |

## Versioning Strategy

- New optional fields → no version bump
- New endpoints → no version bump
- Removed or renamed fields, changed types, changed semantics → new `/v2/` prefix
- Deprecated endpoints respond with a `Deprecation` header and a `Sunset` date; keep them alive at minimum 6 months after the replacement ships
