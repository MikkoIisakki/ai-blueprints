---
name: gitops
description: GitOps principles, branch strategy, environment promotion, image tagging, rollback, and drift prevention.
---

# GitOps

## Core Principle

**Git is the single source of truth for all system state.**

Every change to infrastructure, config, or application code flows through a Git commit. The running system must always reflect what is in the `main` branch. No out-of-band changes, no SSH-and-edit, no manual `docker compose up` in production.

```
Developer -> PR -> CI passes -> Merge to main -> CD applies automatically -> System matches main
```

If the running system differs from `main`, that is a bug.

---

## Branch Strategy — Trunk-Based Development

Use trunk-based development, not GitFlow. `main` is always deployable.

```
main ----------------------------------------------> (always deployable)
        |           |           |
    feature/x   feature/y   fix/z
     (short-lived, < 2 days ideally)
```

**Rules**:
- `main` is protected — no direct pushes, CI must pass before merge
- Feature branches are short-lived — avoid long-running branches that diverge
- One PR per logical change — don't batch unrelated work
- Squash merge to `main` to keep history readable
- Tags mark releases: `v0.1.0`, `v0.2.0` (semantic versioning)

**Branch naming**:
```
feature/<short-description>     feat/add-<thing>
fix/<short-description>         fix/<bug>
chore/<short-description>       chore/update-deps
docs/<short-description>        docs/<topic>
```

---

## Environment Promotion

A typical progression as the system matures:

```
Local (Docker Compose)
    |  developer verifies manually
    v
main branch
    |  CI passes (tests + lint + coverage + migration check)
    v
Single deployed environment      <- auto-deployed on merge to main
    |  smoke tests pass
    v
(Production / multi-tenant)      <- manual approval gate before prod
```

For early-stage / single-user systems: `local -> main -> single environment` is usually enough. No staging needed when brief downtime is tolerable.

For multi-user / production: add a separate `staging` environment that auto-deploys; production requires manual approval in CI.

---

## Image Tagging Strategy

Never deploy `latest` in production. Every deployed image is traceable to a Git commit.

```
# Tag format
ghcr.io/<owner>/<service>:<git-sha>      # primary, immutable
ghcr.io/<owner>/<service>:v0.2.0         # release tag
ghcr.io/<owner>/<service>:main           # branch tip (dev only)
```

Build-and-push workflow:

```yaml
- name: Build and push
  uses: docker/build-push-action@v5
  with:
    context: ./<service>
    target: prod
    push: true
    tags: |
      ghcr.io/${{ github.repository }}/<service>:${{ github.sha }}
      ghcr.io/${{ github.repository }}/<service>:${{ github.ref_name }}
    cache-from: type=gha
    cache-to: type=gha,mode=max
```

---

## CD — Applying Changes

### Single-server (Docker Compose on a VM)

CD workflow connects to the server, updates the compose file, and runs `docker compose up -d`. The server always runs whatever is in `main`.

```bash
# Generic CD script — runs on the deploy target
cd /opt/<app>
git fetch origin
git reset --hard origin/main          # target matches main, always
docker compose pull                   # pull new image tags
docker compose up -d --build          # apply changes
# apply pending migrations (use your migration runner)
```

**No drift allowed**: if someone made a manual change on the host, `git reset --hard origin/main` eliminates it.

### Kubernetes / orchestrated

Use Flux CD or Argo CD for GitOps reconciliation. The cluster continuously watches the manifest directory in `main` and applies any drift. Manual `kubectl apply` is forbidden.

---

## Rollback Strategy

**Rollback = revert the commit in Git, let CD re-apply.**

Never rollback by SSH-ing and running old commands.

```bash
git revert <bad-commit-sha>    # creates a new revert commit
git push origin main           # triggers CD, which applies the revert
```

For a bad DB migration: write a new migration that undoes it. Never run destructive SQL manually against the live DB.

```sql
-- db/migrations/NNN_revert_bad_change.sql
-- Always idempotent — safe to re-run
ALTER TABLE <table> DROP COLUMN IF EXISTS <bad_column>;
```

---

## Drift Prevention

| Risk | Prevention |
|---|---|
| Manual infra changes | `git reset --hard origin/main` in every CD run |
| Untracked config | `.env.example` always kept in sync with required vars |
| Dashboard click-ops | Dashboards provisioned from files; the dashboarding UI is read-only in prod |
| DB schema divergence | All migrations in `db/migrations/`, applied in CI and CD |
| Secrets in code | `gitleaks` (or equivalent) in CI as a hard gate |

Wire `gitleaks` into CI as a hard gate:

```yaml
- name: Check for secrets
  uses: gitleaks/gitleaks-action@v2
  env:
    GITHUB_TOKEN: ${{ secrets.GITHUB_TOKEN }}
```

---

## Pull Request Standards

Every PR must have:
- A descriptive title (`feat:`, `fix:`, `chore:`, `docs:` prefix — Conventional Commits)
- A description explaining **why**, not just what
- CI passing (tests + lint + coverage + migration check)
- At least self-review against the engineer/devops checklist

PR title format examples:

```
feat: add <feature>
fix: <bug>
chore: bump <dependency>
docs: update <topic>
refactor: extract <thing>
test: add edge cases for <behaviour>
ci: add <gate>
```

These commit prefixes enable automated changelog generation.
