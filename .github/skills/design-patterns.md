---
name: design-patterns
description: Software design patterns commonly used in well-structured codebases. When to use each, and the anti-patterns to avoid. For architect and engineer use.
---

# Design Patterns

Pattern names are useful only when they communicate intent. Don't apply a pattern because it sounds clever — apply it when the structural problem it solves is actually present.

Examples below are language-agnostic pseudocode.

---

## Repository Pattern
**Where**: any module that owns data access for an aggregate
**What**: Encapsulates all data access behind a clean interface. Domain modules call repository methods — they never know if data comes from the primary DB, a cache, or a test fixture.

```
class OrderRepository(Protocol):
    def get(self, order_id: OrderId) -> Order | None: ...
    def list_active(self, customer_id: CustomerId) -> list[Order]: ...
    def save(self, order: Order) -> None: ...
```

Domain code calls `orders.get(order_id)` — never raw SQL.

---

## Strategy Pattern
**Where**: any place a family of interchangeable algorithms is needed
**What**: Defines a family of algorithms behind a common interface. Strategies can be swapped without changing the caller.

```
class Scorer(Protocol):
    def score(self, features: FeatureSnapshot) -> ScoreResult: ...

class RuleBasedScorer:    # initial implementation
    def score(self, features: FeatureSnapshot) -> ScoreResult: ...

class MLScorer:           # later, no caller change required
    def score(self, features: FeatureSnapshot) -> ScoreResult: ...
```

The strategy is injected — switching implementations requires no change to the calling pipeline.

---

## Template Method Pattern
**Where**: workflows that share a skeleton across implementations
**What**: Defines the skeleton of an algorithm in a base class, letting subclasses fill in the steps.

```
class BaseIngester:
    def run(self, key, conn) -> None:
        raw = self.fetch(key)               # abstract
        save_raw_snapshot(conn, raw)         # shared
        normalized = self.normalize(raw)     # abstract
        upsert(conn, normalized)             # shared
```

Use sparingly — composition over inheritance is usually cleaner. Reach for this only when the shared skeleton genuinely is fixed and the variations are small.

---

## Factory Pattern
**Where**: any place where the concrete type is selected by a parameter
**What**: Creates the correct object based on input, without the caller knowing the concrete type.

```
def get_ingester(source: str) -> BaseIngester:
    match source:
        case "vendor_a": return VendorAIngester()
        case "vendor_b": return VendorBIngester()
        case _: raise ValueError(f"unknown source: {source}")
```

---

## Observer / Event Pattern
**Where**: pipelines where producers and consumers should not know about each other
**What**: Producer emits events; one or more subscribers react. Decouples producer from downstream behaviour.

Common implementations: a message broker (e.g. Redis Streams, NATS, Kafka), or a database table that downstream workers poll.

---

## Decorator Pattern
**Where**: cross-cutting concerns (retry, logging, timing, auth)
**What**: Wraps a function to add behaviour without modifying it.

```
@retry(max_attempts=3, backoff_factor=2.0)
def fetch(key): ...

@require_auth
def admin_action(...): ...
```

---

## Null Object Pattern
**Where**: anywhere callers would otherwise scatter null checks for "no data" cases
**What**: Return a neutral object instead of `None` so callers don't need null checks.

```
@dataclass
class Signal:
    name: str
    value: float | None
    state: str        # "active", "inactive", "unavailable"
    weight: float

# When data is missing
Signal(name="x", value=None, state="unavailable", weight=0.0)
# Downstream consumer can iterate cleanly without if-None branches
```

---

## SOLID Principles Applied

| Principle | How it applies in practice |
|---|---|
| **Single Responsibility** | Each module owns one concern. The storage module owns DB; the use case module owns workflow; the router owns HTTP shape |
| **Open/Closed** | Add new behaviour by adding a new module; don't modify the closed core. New strategy → new file, not edits to existing strategies |
| **Liskov Substitution** | All implementations of an interface must honour the contract — no stricter preconditions, no weaker postconditions |
| **Interface Segregation** | Many small interfaces beat one large one. Repositories split by aggregate; callers import only what they need |
| **Dependency Inversion** | Domain modules depend on abstract ports, not on concrete drivers. The driver is plugged in at the outer layer |

---

## Anti-Patterns to Avoid

| Anti-pattern | Example | Why |
|---|---|---|
| **God module** | `utils.py` with 500 lines | No clear responsibility; becomes a dumping ground |
| **Primitive obsession** | Passing `str` for an order id everywhere | Loses type safety and domain meaning — wrap in `OrderId` |
| **Anemic domain model** | Data classes with no methods, all logic in service functions | Acceptable for true value objects; smell when invariants live elsewhere |
| **Shotgun surgery** | Adding a new market / feature requires edits in 8 unrelated files | Missing abstraction — there should be one place |
| **Premature abstraction** | Base class for two trivially-different implementations | Wait for the third occurrence before abstracting |
| **Speculative generality** | Hooks and config knobs for use cases nobody has asked for | YAGNI — delete and add when needed |
