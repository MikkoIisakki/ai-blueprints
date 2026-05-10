---
name: architecture-patterns
description: C4 diagramming conventions, CQRS pattern, module boundary rules, and criteria for splitting a modular monolith into services. For architect use.
---

# Architecture Patterns

## C4 Model — Diagram Levels

Use C4 for all architecture diagrams. Use Mermaid for version-controllable text diagrams.

### Level 1 — System Context
Shows the system, its users, and external systems it interacts with. No internal detail.

```mermaid
graph TD
    User([End User])
    System[Your System]
    ExtA[External API A]
    ExtB[External API B]

    User -->|interacts via UI / API| System
    System -->|fetches data from| ExtA
    System -->|publishes events to| ExtB
```

### Level 2 — Container Diagram
Shows deployable units (containers), their responsibilities, and communication.

```mermaid
graph TD
    subgraph Deployment
        API[API Service]
        Worker[Background Worker]
        DB[(Primary Database)]
        Cache[(Cache)]
        Proxy[Reverse Proxy / TLS]
    end

    Worker -->|reads/writes| DB
    API -->|reads/writes| DB
    API -->|reads/writes| Cache
    Proxy -->|proxies| API
```

### Level 3 — Component Diagram
Shows internal structure of a container. Use for complex modules.

```mermaid
graph TD
    subgraph Backend App
        Router[API Routers / Handlers]
        UseCases[Use Cases / Application Services]
        Domain[Domain Models + Rules]
        Storage[Storage / Repositories]
        Common[Common: config, logging, types]
    end

    Router --> UseCases
    UseCases --> Domain
    UseCases --> Storage
    Storage --> Common
```

---

## CQRS — Command Query Responsibility Segregation

A simplified CQRS pattern is often a good fit for systems where read performance and read shape differ materially from write logic:

- **Write path** (Command): ingestion / domain events write through use cases → produce materialized state
- **Read path** (Query): read APIs hit pre-computed projections only

**Rule**: nothing on the read path triggers computation. All reads are against materialized state.

**Why**: decouples read performance from write complexity. Pre-computed projections mean consistent, fast responses regardless of how complex business logic becomes.

Skip CQRS if read and write shapes are essentially the same — it adds complexity that only pays off when projections genuinely diverge from the write model.

---

## Module Boundary Rules

These are starting points; tailor to your project and document deviations with an ADR.

1. **The storage / repository layer is the only place that touches the database.** No other module talks to the DB driver directly.
2. **Routers / handlers contain no business logic.** They parse input, call a use case, and return.
3. **Domain modules do not import each other.** They share only common types.
4. **The `common` / shared layer contains only infrastructure concerns.** No business rules in config or logging modules.
5. **Ingestion writes raw input first, always.** Normalisation happens after the raw record is persisted, so debugging always has the source.

Violations are architectural debt. Raise them with the architect before implementing.

---

## When to Split the Monolith

Splitting into microservices is justified only when at least one of these is true:

| Trigger | Example |
|---|---|
| Independent scaling is required | One workload spikes while another must stay responsive |
| Different deployment cadences | One module updates hourly, another monthly |
| Isolation for multi-tenancy | Per-customer data boundaries required |
| Team ownership boundaries | Different teams own different bounded contexts |
| A component's failure must not cascade | One subsystem failing must not take down the rest |

**Not** justified by: "it seems cleaner", "microservices are modern", "we might need it later".

Default to a modular monolith. Split only when a concrete trigger appears.

---

## Technology Decision Record (TDR) Format

Use this structure when documenting any technology choice (also valid as a flavour of ADR):

```markdown
## TDR-NNN: <Decision Title>

**Date**: YYYY-MM-DD
**Status**: Accepted / Superseded by TDR-NNN

### Context
What problem are we solving? What constraints apply?

### Options Considered
1. **Option A** — pros / cons
2. **Option B** — pros / cons
3. **Option C** — pros / cons

### Decision
Chose Option X because...

### Consequences
- Positive: ...
- Negative / trade-offs: ...
- Revisit when: ...
```
