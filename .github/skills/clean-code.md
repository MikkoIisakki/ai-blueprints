---
name: clean-code
description: Clean code principles and practices. Based on Robert C. Martin's Clean Code and related practices. Mandatory for the engineer agent.
---

# Clean Code

Based on Robert C. Martin's *Clean Code*, Martin Fowler's *Refactoring*, and related practitioner standards. These are not suggestions — they are the bar every implementation must meet.

The examples below use Python-flavoured pseudocode for readability; the rules are language-agnostic. Translate into your language's idioms.

---

## Naming

**Names must reveal intent. If a name requires a comment, rename it.**

```
# Bad
d = 86400
def calc(p, r):
    return p * (1 + r)

# Good
SECONDS_PER_DAY = 86400
def total_with_tax(amount: Money, tax_rate: float) -> Money:
    return amount * (1 + tax_rate)
```

Rules:
- **Classes**: nouns — `OrderRepository`, `EmailValidator`, `PaymentGateway`
- **Functions**: verb phrases — `place_order`, `fetch_invoice`, `validate_address`
- **Booleans**: questions — `is_active`, `has_permission`, `was_processed`
- **No abbreviations** unless universally known in the domain
- **No single-letter variables** except loop counters and well-known math (`i`, `n`, `x`, `y`)
- **No type suffixes** — `customer_list` -> `customers`, `order_dict` -> `orders_by_id`

---

## Functions

**A function does one thing. If you can extract a meaningful sub-function, it does more than one thing.**

```
# Bad — does fetching, normalising, saving, and triggering in one function
def process_record(id, conn):
    raw = api.fetch(id)
    normalized = {k.lower(): v for k, v in raw.items()}
    conn.execute("INSERT INTO records ...", normalized)
    queue.publish("record_processed", id)

# Good — each step is named and independently testable
def ingest_record(id, conn):
    raw = fetch_raw(id)
    save_raw_snapshot(conn, id, raw)
    record = normalize(raw)
    upsert_record(conn, record)
    publish_processed(id)
```

Rules:
- **Small** — if it doesn't fit on one screen, it probably does too much
- **One level of abstraction per function** — don't mix high-level orchestration with low-level detail
- **No hidden side effects** — a function named `compute_score` must not write to the DB
- **Maximum 3 parameters** — if you need more, introduce a data class
- **No boolean flag parameters** — `fetch(id, include_history=True)` -> split into two functions
- **Command/Query separation** — a function either returns a value OR causes a side effect, not both

---

## Classes

```
# Single Responsibility — one reason to change
class CompositeScorer:
    """Computes a composite score from a feature snapshot."""
    # Only scoring logic — no DB, no API calls, no config loading

class OrderRepository:
    """All DB operations for the order table."""
    # Only data access — no business logic
```

Rules:
- **Single Responsibility Principle** — one class, one reason to change
- **Small** — if a class needs a table of contents, split it
- **Cohesion** — methods use most of the instance state; if they don't, extract a class
- **No God classes** — a class named `Manager`, `Handler`, `Util`, or `Processor` is a smell

---

## Comments

**Good code is self-documenting. Comments explain why, not what.**

```
# Bad — restates the code
# Add 1 to i
i += 1

# Bad — describes what the code does (the code already does that)
# Compute the score
score = compute_score(features)

# Good — explains why (not obvious from code)
# Skip the last record — the upstream feed marks it partial until end-of-day
records = records[:-1]

# Good — names a design pattern being applied
# Strategy Pattern: scorer is injected so it can be swapped at runtime
score = self._scorer.score(features)
```

Rules:
- **No commented-out code** — delete it; git history preserves it
- **No redundant comments** — if the code is clear, no comment needed
- **TODO comments** are technical debt — create a ticket in the backlog instead
- **Legal/licence headers** belong in files; other file-level context belongs in the module docstring

---

## Error Handling

```
# Bad — swallows errors silently
try:
    result = upstream.fetch(id)
except Exception:
    pass

# Bad — uses sentinel returns instead of exceptions
def get_record(id) -> Record | None:
    ...
    return None  # caller might forget to check

# Good — specific exceptions, logged, re-raised or handled explicitly
def fetch_record(id):
    try:
        result = upstream.fetch(id)
    except UpstreamError as e:
        logger.error("upstream fetch failed", id=id, error=str(e))
        raise IngestionError(f"failed to fetch {id}") from e
    if result is None:
        raise NoDataError(f"upstream returned no data for {id}")
    return result
```

Rules:
- **Never swallow exceptions** — at minimum log and re-raise
- **Use specific exception types** — define domain exceptions (`ValidationError`, `ConflictError`, `NotFoundError`)
- **Fail fast** — validate inputs at boundaries; don't propagate bad data deep into the system
- **Don't return `None` to indicate failure** — raise a domain exception or use a `Result` type

---

## Data / State

```
# Bad — mutable default arguments (Python-specific footgun, but the principle generalises)
def process(items, tags=["default"]):  # shared mutable state across calls!
    ...

# Bad — data clumps (always passed together -> make a class)
def render(name, street, city, zip, country, phone, email):
    ...

# Good — cohesive data class
@dataclass(frozen=True)
class Address:
    street: str
    city: str
    zip: str
    country: str
```

Rules:
- **Immutable by default** — use frozen records / value objects where the language supports it
- **No mutable default arguments** in function signatures
- **Don't pass primitives when you mean domain objects** — wrap an ID in `OrderId`, an email in `EmailAddress`
- **No global mutable state** — config is read-only after startup

---

## DRY and YAGNI

- **DRY** (Don't Repeat Yourself) — if you copy-paste logic twice, extract it on the third occurrence
- **YAGNI** (You Aren't Gonna Need It) — don't build for hypothetical future requirements. Implement what the AC requires
- **Rule of Three**: tolerate duplication once, refactor on the third occurrence

---

## Boy Scout Rule

**Leave the code cleaner than you found it.**

If you touch a file and see a naming issue, an unnecessary comment, or a function that does two things — fix it in the same PR. Small, continuous improvement prevents rot.
