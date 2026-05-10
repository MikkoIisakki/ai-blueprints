# <Project Name> — Implementation Plan

**Vision**: <one-sentence vision for the project>

**Current date**: YYYY-MM-DD
**Current phase**: Phase N — <name>

This document is the source of truth for what is being built and in what order. The orchestrator routes work strictly within the current phase; future-phase work is rejected until the current phase exits cleanly.

---

## Phase 0 — Spike / Visual Proof (optional)

Goal: validate the riskiest assumption with the smallest possible end-to-end slice. Skip this phase if the core technical approach is already proven.

### Tasks

| # | Task | Status | Notes |
|---|---|---|---|
| 0.1 | <task> | Todo | <notes> |
| 0.2 | <task> | Todo | <notes> |

### Exit Criteria

- <observable evidence that the core approach works>
- Failure cases are documented before moving forward.

---

## Phase 1 — Foundation

Goal: project structure, CI, baseline data path or feature, repeatable local setup.

### Tasks

| # | Task | Status | Notes |
|---|---|---|---|
| 1.1 | Repository skeleton + Docker Compose + Makefile | Todo | |
| 1.2 | CI quality gates green (lint / type / tests / coverage) | Todo | See `.github/workflows/ci.yml` |
| 1.3 | First end-to-end happy path | Todo | |
| 1.4 | Initial ADRs for stack and architecture choices | Todo | `decisions/` |

### Definition of Done

- [ ] All tasks above marked done
- [ ] CI green on `main`
- [ ] `make fresh` brings up a working system from a clean clone
- [ ] All Phase 1 stories in `product-manager.md` accepted
- [ ] Phase 1 risk review complete (`docs/risks/risk-register.md`)

---

## Phase 2 — Core Features

Goal: deliver the primary value proposition end-to-end.

### Tasks

| # | Task | Status | Notes |
|---|---|---|---|
| 2.1 | <task> | Todo | |
| 2.2 | <task> | Todo | |

### Definition of Done

- [ ] All Phase 2 stories accepted
- [ ] CI green
- [ ] Documentation updated (architecture, API, runbooks)
- [ ] Phase 2 risk review complete

---

## Phase 3 — Operational Hardening

Goal: alerts, dashboards, observability, runbooks. Ready for unattended operation.

### Tasks

| # | Task | Status | Notes |
|---|---|---|---|
| 3.1 | Health check endpoints (`/v1/health`, `/v1/health/ready`) | Todo | See `observability` skill |
| 3.2 | Structured JSON logging in all services | Todo | |
| 3.3 | Alert rules provisioned as code | Todo | |
| 3.4 | Dashboards provisioned as code | Todo | |
| 3.5 | Runbooks for common failure modes | Todo | `docs/runbooks/` |

### Definition of Done

- [ ] All required runbooks present (`devops-standards`)
- [ ] Alerts fire on simulated failures
- [ ] Phase 3 risk review complete

---

## Phase 4 — Polish / Production Readiness

Goal: validation, deployment, hardening for production use.

### Tasks

| # | Task | Status | Notes |
|---|---|---|---|
| 4.1 | Production deployment via CD | Todo | See `gitops` skill |
| 4.2 | Backups + restore drill | Todo | See `devops-standards` |
| 4.3 | Security review | Todo | See `security` skill |
| 4.4 | Performance baselines documented | Todo | |

### Definition of Done

- [ ] System deployed and running in production
- [ ] Restore drill executed at least once
- [ ] Phase 4 risk review complete

---

## Key Decisions (Settled)

Track major decisions here for quick reference. Each should also have a full ADR in `decisions/`.

| ID | Decision | Date | ADR |
|---|---|---|---|
| - | <decision summary> | YYYY-MM-DD | `decisions/NNN-<title>.md` |

---

## Open Risks

See `docs/risks/risk-register.md` for the full risk register. High/Critical open risks block phase progression — see `risk-management` skill.

---

## Cross-Phase Guardrails

- Every new behaviour ships with a test (TDD — see `test-driven-development` skill)
- Every infra change is in git (GitOps — see `gitops` skill)
- Every significant decision is an ADR (see `documentation-standards` skill)
- Every PR passes the full CI quality gate before merge

---

## Immediate Next Steps

1. <next task — pick from the current phase>
2. <next task>
3. <next task>
