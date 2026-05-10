---
name: security
description: Trust boundaries, secret management, API key handling, and auth patterns. For architect and devops use.
---

# Security

## Trust Boundaries

```
[ Public Internet ]
       |
   [ Reverse proxy (TLS termination) ]    <- only entry point
       |
   +---+---------------------+
   |   front-tier            |
   |   API (and any UI)      |
   +---+---------------------+
       |
   +---+---------------------+
   |   back-tier (internal)  |
   |   Workers, DB, Cache    |
   +-------------------------+
```

**Rules**:
- The DB is never exposed outside `back-tier` — no port binding to host in production
- Workers, schedulers, and background jobs have no public interface
- Internal admin UIs are reachable only via the proxy with auth — not directly on their service ports
- The API is the only component allowed to call external services from the application layer

---

## Secret Management

### Local + small-scale deploy
- All secrets in `.env`; never committed to git
- `.env.example` committed with placeholder values only
- `.gitignore` must include `.env`
- Secrets read from environment variables only — never hardcoded

### CI / CD
- Stored in the CI provider's secret store (e.g. GitHub Repository Secrets)
- Referenced via `${{ secrets.NAME }}` — never echoed in run output
- Action / workflow versions pinned to commit SHAs (not tags) in production workflows — prevents supply-chain attacks via tag rewriting

### Larger-scale / multi-tenant
- Use a managed secrets store (e.g. AWS Secrets Manager, HashiCorp Vault, GCP Secret Manager)
- For Kubernetes: use the External Secrets Operator (or equivalent) to sync from the secrets store; never use raw `kubectl create secret` in CI logs

---

## API Key Handling

- External API keys read once at startup via a typed settings / config object — never scattered `os.environ.get(...)` calls through the code
- Keys never logged, even at DEBUG level
- Rate-limit state stored in DB or cache; keys themselves never passed between services as part of normal traffic

```
# Pattern — central typed settings
class Settings:
    db_url: str
    third_party_a_key: str
    third_party_b_key: str

    # loaded once at startup, frozen thereafter
```

---

## Authentication

- For multi-user systems: use an established solution (e.g. an OIDC provider, Auth0, Supabase Auth, Clerk, or a battle-tested framework integration). Never roll a custom auth implementation
- Design before implementing: users table, session management, password hashing (`argon2`/`bcrypt` — never plain SHA), CSRF, refresh-token rotation
- For row-level access control, prefer DB-level enforcement (e.g. Postgres RLS) over relying on app-layer filters alone

---

## Data Sensitivity

Define a sensitivity table per project. Generic shape:

| Data | Sensitivity | Handling |
|---|---|---|
| Credentials, API keys | High | Secrets store only; never logged |
| Personal data (PII) | High | Encrypted at rest; access logged; minimised |
| Internal ops data | Medium | Internal access only |
| Public data | Low | Standard DB access |

Apply the principle of least privilege: every component has the minimum data access it needs to do its job, and nothing more.

---

## SQL Injection

The single most common high-severity vulnerability. **Always use parameterised queries.**

```
# CRITICAL vulnerability — never
db.execute(f"SELECT * FROM users WHERE id = '{user_id}'")

# Correct
db.execute("SELECT * FROM users WHERE id = $1", user_id)
```

This rule has no exceptions. ORMs do this for you; raw SQL does not — be explicit.

---

## Reverse Proxy Security Headers

Configure on the proxy for production. Example with Caddy:

```caddyfile
api.example.com {
    header {
        X-Content-Type-Options nosniff
        X-Frame-Options DENY
        Referrer-Policy strict-origin-when-cross-origin
        Strict-Transport-Security "max-age=31536000; includeSubDomains"
    }
    reverse_proxy api:8000
}
```

Equivalent middleware exists for nginx, Traefik, etc. The principle is the same.

---

## Dependency Security

- All dependencies pinned (see `devops-standards`)
- CI runs a vulnerability audit on every PR (`pip-audit`, `npm audit`, `govulncheck`, etc.)
- Container images scanned with `trivy` or equivalent
- Forbidden licences (GPL/AGPL/SSPL for commercial) blocked in CI

---

## Logs and Audit

- Authentication events logged (success and failure)
- Admin / privileged actions logged with actor and timestamp
- Logs themselves never contain credentials, full auth tokens, or PII (mask before emitting)
- Log retention defined per data sensitivity in `docs/runbooks/`
