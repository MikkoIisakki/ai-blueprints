---
name: documentation-standards
description: Documentation responsibilities per agent role, ADR format, README standards, docstring conventions, API doc generation, and changelog process. Used by all agents.
---

# Documentation Standards

## Principle: Documentation as Code

Documentation lives in the repo, versioned alongside the code it describes. A doc that diverges from the code is worse than no doc — it misleads.

**Rules**:
- Every doc change ships in the same PR as the code change it documents
- Docs are reviewed like code — vague or stale docs are rejected in the DoD check
- No external wiki, no Confluence, no Google Docs — everything in `docs/` or inline

---

## Documentation by Agent Role

### Domain expert → `docs/analysis/` (or `docs/<domain>/`)
- Domain specifications, algorithm or technique design
- Threshold / weighting rationale
- Limitations, failure modes, open questions

### Architect → `decisions/` and `docs/architecture/`
- Architecture Decision Records (ADRs) — one file per decision
- System context, container, and component diagrams (Mermaid in `docs/architecture/`)
- Data model documents (`docs/architecture/data-model.md`)
- NFR matrix (`docs/architecture/nfr-matrix.md`)

### Engineer → inline + `docs/`
- Docstrings on all public functions, methods, modules, and classes
- Module-level `README.md` for non-trivial modules
- `CHANGELOG.md` entries (auto-generated from Conventional Commits)

### DevOps → `docs/runbooks/`
- Operational runbooks (one per failure scenario)
- Deployment guide (`docs/runbooks/deployment.md`)
- Local setup guide (`docs/runbooks/local-setup.md`)

### Product Manager → `docs/requirements/`
- Requirement traceability matrix (`docs/requirements/traceability.md`)
- Change log (`docs/requirements/changes.md`)
- Phase retrospective notes

---

## Architecture Decision Records (ADRs)

ADRs live in `decisions/`. Every significant architecture or technology choice gets one. They are append-only — never edit a past ADR; write a new one that supersedes it.

### File naming
`decisions/NNN-short-title.md` — e.g. `decisions/001-modular-monolith.md`

### ADR template

See `decisions/000-adr-template.md` in this repo for the canonical template.

```markdown
# ADR-NNN: <Title>

**Date**: YYYY-MM-DD
**Status**: Proposed | Accepted | Superseded by ADR-NNN
**Deciders**: architect, [orchestrator if cross-cutting]

## Context

What is the problem or situation that requires a decision?
What constraints apply (budget, timeline, existing stack, team size)?

## Options Considered

### Option 1: <Name>
- **Pros**: ...
- **Cons**: ...

### Option 2: <Name>
- **Pros**: ...
- **Cons**: ...

## Decision

Chose Option X because [specific reason tied to context and constraints].

## Consequences

**Positive**:
- ...

**Negative / trade-offs**:
- ...

**Revisit when**:
- [concrete trigger, not "if we need to"]
```

### When to write an ADR
- Technology choice (language, framework, database, queue)
- Architectural pattern (monolith vs services, CQRS, event sourcing)
- Data model decision with long-term implications
- Any decision that, if changed later, would require significant rework

Do NOT write an ADR for: implementation details, library internals, variable naming.

---

## Docstrings

All public functions, classes, and modules must have docstrings, in your language's conventional style. Cover:

- What the function does (one-line summary)
- Args and their meanings
- Return value
- Exceptions raised and when
- Pre- and post-conditions worth knowing

```
def compute_score(features: FeatureSnapshot, length: int = 14) -> Score:
    """Compute a composite score from a feature snapshot.

    Args:
        features: Snapshot of input features in canonical order.
        length: Lookback window. Defaults to 14.

    Returns:
        Score with a numeric value and a state in
        ('strong', 'neutral', 'weak', 'unavailable').

    Raises:
        ValueError: if features is empty.
    """
```

**Module docstrings** (top of every file): describe purpose, what the module reads/writes, and important constraints.

**When docstrings are NOT required**:
- Private helpers — only if the logic is non-obvious
- Test functions — the test name is the documentation
- Trivial dataclass fields — use field-level descriptions in your model framework

---

## Module README

Non-trivial modules (more than ~3 files, or non-obvious design) get a `README.md`:

```markdown
# Module: <name>

<What this module does in one paragraph.>

## Responsibilities
- Reads from: ...
- Writes to: ...
- Does NOT: ...

## Files
- `<file>.py` — ...
- `<file>.py` — ...

## Adding a New <thing>
1. ...
2. ...
```

---

## API Documentation

If the project exposes an API, the OpenAPI (or equivalent) spec is part of the contract.

- Every endpoint has a summary and description
- Every response model has field descriptions and at least one example
- The generated spec is committed to the repo with every API-changing PR
- Breaking changes require a new version prefix (see `api-design`)

---

## Changelog

`CHANGELOG.md` lives at the repo root. Updated on every release (version tag).

Generated from Conventional Commits using `git-cliff`, `conventional-changelog`, or equivalent:

```bash
# Generate changelog for a new release
git cliff --tag v0.2.0 --output CHANGELOG.md
```

Format follows Keep a Changelog:

```markdown
# Changelog

## [0.2.0] - YYYY-MM-DD

### Added
- New feature X (#12)

### Fixed
- Bug Y (#15)

### Changed
- Reworked Z (#14)
```

---

## Docs Folder Structure

```
docs/
  analysis/               <- domain expert: specs, algorithm docs
  architecture/           <- architect: diagrams, data model, NFR matrix
  requirements/           <- product-manager: RTM, change log
  runbooks/               <- devops: operational procedures
  api/                    <- auto-generated API spec snapshot

decisions/                <- architect: ADRs (repo root level)

CHANGELOG.md              <- repo root
```

---

## Living Documentation Rules

1. **PRs that change behaviour must update the relevant doc in the same commit** — no "I'll update the docs later"
2. **Stale docs are bugs** — if you find a doc that contradicts the code, fix the doc (or the code) immediately
3. **ADRs are append-only** — mark old ones as `Superseded`, write a new one
4. **Dashboards are docs** — they visualise system behaviour; keep them accurate and provisioned as code
5. **Test names are docs** — `test_score_below_threshold_returns_inactive` tells you the rule; write test names as specifications
