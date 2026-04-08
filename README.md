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

22 methodology skills covering: clean architecture, TDD, code quality, systematic debugging, verification, risk management, documentation, requirements, design patterns, API design, security, observability, GitOps, DevOps standards, Docker Compose, architecture patterns, data modeling, code review, performance testing, caching, event-driven patterns.

### Supporting Files

- `.github/workflows/ci.yml` — CI skeleton (fill in paths/tools for your stack)
- `.github/PULL_REQUEST_TEMPLATE/review.md` — PR template
- `decisions/000-adr-template.md` — ADR format
- `docs/risks/risk-register.md` — empty risk register with format
- `docs/requirements/traceability.md` — empty RTM
- `Makefile` — standard targets (up, down, migrate, seed, test, fresh)
- `.gitignore` — Python, Node, macOS, Docker
- `.env.example` — env var template
- `scripts/sync-blueprints.sh` — pull updates from this repo into existing projects

## Starting a New Project

1. **GitHub → "Use this template"** → creates a full independent copy
2. Add your domain agent to `.github/agents/` (e.g. `analyst.md`, `coach.md`)
3. Add domain skills to `.github/skills/`
4. Fill in the `## Project Context` section in `architect.md`
5. Fill in the `## Phase Gates` in `orchestrator.md`
6. Fill in the `## Backlog by Phase` in `product-manager.md`
7. Populate `docs/risks/risk-register.md` with initial risks
8. Fix `<your-*>` placeholders in `.github/workflows/ci.yml` and `Makefile`

## Keeping Projects Updated

When this repo improves (better skills, refined agents), sync changes into existing projects:

```bash
# From your project root
bash scripts/sync-blueprints.sh
```

This updates generic skills and agents. Your domain agents, risk register, decisions, and project-specific config are never touched.

## What to NOT put here

- Domain knowledge (investment analysis, biomechanics, etc.) → project only
- Project-specific architecture decisions → project `decisions/`
- Populated risk registers → project `docs/risks/`
- Stack-specific tools that aren't universally applicable

## Projects Using This Template

- [recommendator](https://github.com/MikkoIisakki/recommendator) — stock recommendation system
- [motion-detective](https://github.com/MikkoIisakki/motion-detective) — Olympic weightlifting technique analysis
