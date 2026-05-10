# ai-blueprints

GitHub Template Repository — generic AI team setup for software projects.

Provides a coordinated team of AI agents with shared methodology, phase discipline, and domain-agnostic process skills. Use this as the starting point for every new project.

## What's Included

### Agents (`.github/agents/`)

| Agent | Role |
|---|---|
| `orchestrator` | Coordinates the team, enforces phase gates, routes tasks |
| `product-manager` | User stories, acceptance criteria, backlog, validation |
| `architect` | C4 diagrams, data models, API contracts, ADRs, NFR analysis |
| `engineer` | TDD implementation, self-review, clean code |
| `devops` | Docker Compose, CI/CD, everything-as-code |
| `reviewer` | Independent code review before merge |

**Not included**: domain-specific agents (analyst, coach, data-scientist). Add one per project.

### Skills (`.github/skills/`)

17 methodology skills, all stack-agnostic:

| Skill | What it covers |
|---|---|
| `clean-architecture` | Dependency rule, layer boundaries, ports & adapters |
| `clean-code` | Naming, function size, comments, error handling |
| `test-driven-development` | Red/Green/Refactor, test pyramid, fixtures |
| `code-quality-tools` | Lint / type / coverage / security / complexity gates |
| `systematic-debugging` | Root-cause-first protocol; no guess-and-check |
| `verification-before-completion` | Evidence-first DoD enforcement |
| `architecture-patterns` | C4, CQRS, module boundaries, when to split |
| `design-patterns` | Repository, Strategy, Factory, etc. + anti-patterns |
| `api-design` | REST conventions, versioning, error codes, pagination |
| `documentation-standards` | ADRs, docstrings, README, changelog |
| `requirements-management` | RTM, MoSCoW, change management, NFR ownership |
| `risk-management` | Risk classification, FMEA, register, escalation |
| `security` | Trust boundaries, secrets, auth, dependency hygiene |
| `observability` | Logs, healthchecks, freshness/staleness, alerts |
| `gitops` | Trunk-based dev, image tagging, rollback, drift prevention |
| `devops-standards` | Dependency mgmt, container hygiene, runbooks, backups |
| `docker-compose-patterns` | Compose conventions, healthchecks, network tiers |

### Supporting Files

- `.github/workflows/ci.yml` — CI skeleton (fill in paths/tools for your stack)
- `.github/PULL_REQUEST_TEMPLATE/review.md` — PR template
- `decisions/000-adr-template.md` — ADR format
- `docs/PLAN.md` — phase-based implementation plan template
- `docs/risks/risk-register.md` — empty risk register with format
- `docs/requirements/traceability.md` — empty RTM
- `docs/requirements/changes.md` — change log template
- `Makefile` — standard targets (up, down, migrate, seed, test, fresh)
- `.gitignore` — Python, Node, macOS, Docker baseline
- `.env.example` — env var template
- `scripts/sync-blueprints.sh` — pull updates from this repo into existing projects

## Starting a New Project

1. **GitHub → "Use this template"** → creates a full independent copy
2. Add your domain agent to `.github/agents/` (e.g. `analyst.md`, `coach.md`, `data-scientist.md`)
3. Add domain-specific skills to `.github/skills/` (e.g. `pose-estimation.md`, `factor-research.md`)
4. Fill in the `## Project Context` section in `architect.md`
5. Fill in the `## Phase Gates` in `orchestrator.md`
6. Fill in the `## Backlog by Phase` in `product-manager.md`
7. Replace placeholders in `docs/PLAN.md` with your real phases and tasks
8. Populate `docs/risks/risk-register.md` with initial risks
9. Replace `<your-*>` placeholders in `.github/workflows/ci.yml` and `Makefile` for your stack

## Keeping Projects Updated

When this repo improves (better skills, refined agents), sync changes into existing projects:

```bash
# From your project root
bash scripts/sync-blueprints.sh
```

This updates generic skills and agents. Your domain agents, risk register, decisions, and project-specific config are never touched.

## What to NOT put here

- Domain knowledge (investment analysis, biomechanics, energy markets, etc.) → project only
- Project-specific architecture decisions → project `decisions/`
- Populated risk registers → project `docs/risks/`
- Stack-specific tools that aren't universally applicable → use `<your-*>` placeholders instead
