---
name: clean-architecture
description: Clean Architecture principles. Based on Robert C. Martin's Clean Architecture. Defines dependency rules, layer boundaries, and how domain logic is protected from infrastructure concerns. For architect use.
---

# Clean Architecture

Based on Robert C. Martin's *Clean Architecture* and Domain-Driven Design principles. The goal is a system where business rules are independent of frameworks, databases, and external APIs — they can be tested without any infrastructure running.

---

## The Dependency Rule

**Source code dependencies must point inward. Inner layers know nothing about outer layers.**

```
+---------------------------------------------+
|  Frameworks & Drivers (outermost)           |
|  Web framework, DB driver, external SDKs    |
|                                             |
|  +---------------------------------------+  |
|  |  Interface Adapters                   |  |
|  |  routers/handlers, repositories,      |  |
|  |  ingestion adapters                   |  |
|  |                                       |  |
|  |  +---------------------------------+  |  |
|  |  |  Application / Use Cases        |  |  |
|  |  |  Business workflows that        |  |  |
|  |  |  orchestrate domain entities    |  |  |
|  |  |                                 |  |  |
|  |  |  +---------------------------+  |  |  |
|  |  |  |  Domain / Entities        |  |  |  |
|  |  |  |  Pure data + invariants   |  |  |  |
|  |  |  |  + domain exceptions      |  |  |  |
|  |  |  +---------------------------+  |  |  |
|  |  +---------------------------------+  |  |
|  +---------------------------------------+  |
+---------------------------------------------+

Arrows point inward only. Domain never imports from storage. Use cases never import from routers.
```

---

## Layers

### Layer 1 — Domain Entities
Pure data classes / value objects, domain invariants, and domain exceptions. No imports from any other project module. No framework dependencies.

```
# Allowed imports: language stdlib only
# Examples of what lives here:
#   - immutable value objects (Money, EmailAddress, OrderId)
#   - aggregates with invariants (Order, Account)
#   - domain exceptions (DomainError, ValidationError, ConflictError)
```

If you can't construct a domain object without first booting a framework or hitting a DB, the boundary has leaked.

---

### Layer 2 — Use Cases / Application Services
Business workflows. Orchestrate domain entities. Call out to repositories and external systems through **port interfaces**, never the concrete driver.

```
# A use case looks like:
class PlaceOrder:
    def __init__(self, orders: OrderRepository, payments: PaymentGateway): ...
    def execute(self, command: PlaceOrderCommand) -> OrderId: ...

# Allowed imports: domain + ports + language stdlib
# Forbidden: concrete DB drivers, web framework, vendor SDKs
```

Use cases are where TDD has the most leverage — they should be unit-testable with fakes injected for every port.

---

### Layer 3 — Interface Adapters
Translate between domain types and external formats: DB rows ↔ domain objects, HTTP requests ↔ commands, vendor payloads ↔ domain events.

This is where:
- **Repositories** implement domain ports backed by the real DB driver
- **Routers / handlers** parse HTTP, call a use case, render the response
- **Anti-corruption layers** translate vendor formats into domain types

```
# Routers contain NO business logic — they:
#   1. parse input
#   2. invoke a use case
#   3. render the result
#
# Repositories contain NO business logic — they:
#   1. read/write rows
#   2. map rows to domain objects
```

---

### Layer 4 — Frameworks & Drivers
The outermost ring. Wiring code, web framework boot, DB pool setup, vendor SDK initialisation. Pure plumbing — no business rules. This is the *only* layer allowed to know which web framework or which DB driver you use.

---

## Dependency Inversion via Ports

Use cases depend on **ports** (interfaces) defined alongside the domain, not on concrete adapters:

```
# domain/ports.py
class OrderRepository(Protocol):
    def get(self, order_id: OrderId) -> Order | None: ...
    def save(self, order: Order) -> None: ...

# use_cases/place_order.py — depends on the port
class PlaceOrder:
    def __init__(self, orders: OrderRepository): ...

# adapters/postgres_orders.py — implements the port
class PostgresOrderRepository:
    def get(self, order_id: OrderId) -> Order | None: ...
    def save(self, order: Order) -> None: ...

# In tests: inject an in-memory fake. No DB needed.
# In production: inject the postgres adapter.
```

This is what makes the domain testable in milliseconds without infrastructure.

---

## Screaming Architecture

**The top-level structure should scream what the system does, not what framework it uses.**

```
# Anti-pattern — screams "it's a web app"
app/
  controllers/
  models/
  views/

# Good — screams what the system actually does
app/
  ordering/         <- accept and place orders
  billing/          <- invoice + collect payment
  inventory/        <- reserve and release stock
  notifications/    <- notify customers
```

Framework names belong inside the outermost layer, not at the top.

---

## Anti-Corruption Layer

Where the system touches an external API or vendor SDK, put a thin **anti-corruption layer** that translates the vendor's shape into a domain shape. The rest of the system never sees the vendor's payloads.

```
# adapters/<vendor>/normalize.py
def normalize_payload(raw: dict) -> DomainEvent:
    """Vendor-shaped dict -> domain event. The rest of the system
    never knows the vendor's field names."""
```

If the vendor changes their schema tomorrow, only this file changes.

---

## Architecture Fitness Functions

These are tests that verify architectural rules are not violated. Run them in CI alongside unit tests.

Common checks:

- Domain layer must not import any framework, DB driver, or vendor SDK
- Use cases must not import from adapter modules
- Routers / handlers must not import business logic directly
- Cross-bounded-context imports must go through a published interface, not internals

A simple implementation: walk the import AST in tests and assert allowed sets. The exact checks depend on your language and project layout — but every project should have at least one fitness function so the dependency rule is enforced automatically, not by reviewer attention.

---

## When to Apply

Clean Architecture pays off when:

- Business rules outlive the frameworks (which they always do)
- The system has more than trivial domain logic
- You expect the system to live for years and replace at least one piece of infrastructure during that time

For a five-line script or a throwaway prototype it is overkill. For anything with a non-trivial backlog and an expected lifetime measured in years, the discipline pays back many times over.
